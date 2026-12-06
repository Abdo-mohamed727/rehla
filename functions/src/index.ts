import { logger } from "firebase-functions";
import { defineSecret } from "firebase-functions/params";
import { HttpsError, onCall } from "firebase-functions/v2/https";

const placesApiKey = defineSecret("GOOGLE_MAPS_API_KEY");
const maxActivities = 30;
const maxTextLength = 200;

type Attribution = {
  displayName: string;
  uri?: string;
};

type PhotoData = {
  imageUrl: string;
  attributions: Attribution[];
};

type ActivityTarget = {
  dayIndex: number;
  activityIndex: number;
  query: string;
};

export const enrichTripPhotos = onCall(
  {
    region: "us-central1",
    maxInstances: 2,
    timeoutSeconds: 120,
    enforceAppCheck: true,
    secrets: [placesApiKey],
  },
  async (request) => {
    const requestData = asRecord(request.data, "request");
    const trip = asRecord(requestData.trip, "trip");
    const destination = boundedText(trip.destination, "destination");
    const days = asArray(trip.days, "days");
    const activityTargets: ActivityTarget[] = [];

    for (let dayIndex = 0; dayIndex < days.length; dayIndex += 1) {
      const day = asRecord(days[dayIndex], `days[${dayIndex}]`);
      const activities = asArray(day.activities, `days[${dayIndex}].activities`);
      for (
        let activityIndex = 0;
        activityIndex < activities.length;
        activityIndex += 1
      ) {
        const activity = asRecord(
          activities[activityIndex],
          `days[${dayIndex}].activities[${activityIndex}]`,
        );
        const title = boundedText(activity.title, "activity title", true);
        const location = boundedText(
          activity.location,
          "activity location",
          true,
        );
        const query = [title, location, destination]
          .filter((part) => part.length > 0)
          .join(", ");
        if (query.length > 0) {
          if (activityTargets.length >= maxActivities) {
            throw new HttpsError(
              "invalid-argument",
              `A trip can contain at most ${maxActivities} activities for photo lookup.`,
            );
          }
          activityTargets.push({ dayIndex, activityIndex, query });
        }
      }
    }

    const coverQuery = destination;
    const allQueries = [
      coverQuery,
      ...activityTargets.map((target) => target.query),
    ];
    const queryByKey = new Map<string, string>();
    for (const query of allQueries) {
      queryByKey.set(normalizeQuery(query), query);
    }

    const photos = await mapWithConcurrency(
      Array.from(queryByKey.entries()),
      4,
      async ([key, query]) => [key, await findPhoto(query, placesApiKey.value())] as const,
    );
    const photoByQuery = new Map(photos);
    const cover = photoByQuery.get(normalizeQuery(coverQuery)) ?? null;
    const activities = activityTargets.flatMap((target) => {
      const photo = photoByQuery.get(normalizeQuery(target.query));
      return photo == null
        ? []
        : [
            {
              dayIndex: target.dayIndex,
              activityIndex: target.activityIndex,
              ...photo,
            },
          ];
    });

    return { cover, activities };
  },
);

async function findPhoto(
  textQuery: string,
  apiKey: string,
): Promise<PhotoData | null> {
  const searchResponse = await fetch(
    "https://places.googleapis.com/v1/places:searchText",
    {
      method: "POST",
      headers: {
        "Content-Type": "application/json",
        "X-Goog-Api-Key": apiKey,
        "X-Goog-FieldMask": "places.photos",
      },
      body: JSON.stringify({ textQuery, maxResultCount: 5 }),
      signal: AbortSignal.timeout(15_000),
    },
  );
  if (!searchResponse.ok) {
    logger.error("Places Text Search failed", {
      status: searchResponse.status,
    });
    throw new HttpsError("unavailable", "Place photo search is unavailable.");
  }

  const searchData = (await searchResponse.json()) as {
    places?: Array<{
      photos?: Array<{
        name?: string;
        authorAttributions?: Array<{
          displayName?: string;
          uri?: string;
        }>;
      }>;
    }>;
  };
  const photo = searchData.places
    ?.flatMap((place) => place.photos ?? [])
    .find((candidate) => candidate.name != null);
  if (photo?.name == null) return null;

  const mediaUrl = new URL(
    `https://places.googleapis.com/v1/${photo.name}/media`,
  );
  mediaUrl.searchParams.set("maxWidthPx", "1280");
  mediaUrl.searchParams.set("skipHttpRedirect", "true");
  const mediaResponse = await fetch(mediaUrl, {
    headers: { "X-Goog-Api-Key": apiKey },
    signal: AbortSignal.timeout(15_000),
  });
  if (!mediaResponse.ok) {
    logger.error("Places Photo media request failed", {
      status: mediaResponse.status,
    });
    throw new HttpsError("unavailable", "Place photo retrieval is unavailable.");
  }

  const mediaData = (await mediaResponse.json()) as { photoUri?: unknown };
  if (typeof mediaData.photoUri !== "string") {
    throw new HttpsError("unavailable", "Places returned no photo URL.");
  }
  const imageUrl = new URL(mediaData.photoUri);
  if (imageUrl.protocol !== "https:") {
    throw new HttpsError("unavailable", "Places returned an invalid photo URL.");
  }

  return {
    imageUrl: imageUrl.toString(),
    attributions: (photo.authorAttributions ?? [])
      .filter(
        (attribution): attribution is { displayName: string; uri?: string } =>
          typeof attribution.displayName === "string" &&
          attribution.displayName.length > 0,
      )
      .map((attribution) => ({
        displayName: attribution.displayName,
        ...(typeof attribution.uri === "string" ? { uri: attribution.uri } : {}),
      })),
  };
}

async function mapWithConcurrency<T, R>(
  values: T[],
  concurrency: number,
  mapper: (value: T) => Promise<R>,
): Promise<R[]> {
  const results = new Array<R>(values.length);
  let nextIndex = 0;
  await Promise.all(
    Array.from({ length: Math.min(concurrency, values.length) }, async () => {
      while (nextIndex < values.length) {
        const index = nextIndex;
        nextIndex += 1;
        results[index] = await mapper(values[index]);
      }
    }),
  );
  return results;
}

function asRecord(value: unknown, field: string): Record<string, unknown> {
  if (typeof value !== "object" || value === null || Array.isArray(value)) {
    throw new HttpsError("invalid-argument", `Expected ${field} to be an object.`);
  }
  return value as Record<string, unknown>;
}

function asArray(value: unknown, field: string): unknown[] {
  if (!Array.isArray(value)) {
    throw new HttpsError("invalid-argument", `Expected ${field} to be a list.`);
  }
  return value;
}

function boundedText(
  value: unknown,
  field: string,
  allowEmpty = false,
): string {
  if (value == null && allowEmpty) return "";
  if (
    typeof value !== "string" ||
    value.length > maxTextLength ||
    (!allowEmpty && value.trim().length === 0)
  ) {
    throw new HttpsError("invalid-argument", `Invalid ${field}.`);
  }
  return value.trim();
}

function normalizeQuery(value: string): string {
  return value.trim().replace(/\s+/g, " ").toLowerCase();
}

export {};
