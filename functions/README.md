# Trip photo enrichment

The `enrichTripPhotos` callable resolves the trip destination and activities
with Google Places API (New), then returns only photo URLs and their author
attributions. Gemini remains responsible for trip text; it must not provide
photo URLs or photo references.

## Setup and deployment

1. Enable Cloud Functions and Places API (New) for the Firebase/Google Cloud
   project, and enable billing. Restrict the Places API key to Places API (New).
2. Store the key as a Functions secret:

   ```powershell
   firebase functions:secrets:set GOOGLE_MAPS_API_KEY --project gen-ui-dffc4
   ```

3. Configure Firebase App Check for the Android and iOS apps in the Firebase
   Console. Debug builds use the App Check debug providers; register each
   displayed debug token in the console. Release builds use Play Integrity on
   Android and App Attest with Device Check fallback on Apple platforms.
4. Deploy the callable:

   ```powershell
   firebase deploy --only functions --project gen-ui-dffc4
   ```

The callable is in `us-central1`, requires App Check, limits each trip to 30
activity photo lookups, deduplicates identical search queries within a trip,
and bounds concurrent Places requests. Missing photos are returned as absent;
Places/network errors leave the original trip usable with image fallbacks.

Photo URLs are supplied by the Places Photo endpoint and can expire. The app
does not persist photo URLs or photo references. Display the returned
attributions alongside each photo; the UI also labels Places imagery as Google
Maps content.
