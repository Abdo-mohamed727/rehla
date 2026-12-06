import 'package:flutter/material.dart';
import 'package:genui/genui.dart';
import 'package:json_schema_builder/json_schema_builder.dart';

import '../../features/trips/models/trip.dart';
import '../../features/trips/screens/trip_details_screen.dart';
import '../../features/trips/services/trip_photo_service.dart';
import '../../features/trips/widgets/trip_preview_card.dart';

final _activitySchema = S.object(
  properties: {
    'time': S.string(description: 'The activity start time.'),
    'title': S.string(description: 'The activity title.'),
    'description': S.string(description: 'What the activity involves.'),
    'location': S.string(description: 'The activity location, when known.'),
  },
  required: ['time', 'title', 'description'],
);

final _tripDaySchema = S.object(
  properties: {
    'dayNumber': S.integer(description: 'The day number, starting at 1.'),
    'title': S.string(description: 'A short title for this day.'),
    'activities': S.list(
      items: _activitySchema,
      description: 'The complete list of activities for this day.',
    ),
  },
  required: ['dayNumber', 'title', 'activities'],
);

final _tripSchema = S.object(
  properties: {
    'title': S.string(description: 'The trip title.'),
    'destination': S.string(description: 'The trip destination.'),
    'duration': S.integer(description: 'Trip length in whole days.'),
    'totalBudget': S.number(description: 'Estimated total budget as a number.'),
    'currency': S.string(description: 'Currency code for the total budget.'),
    'days': S.list(
      items: _tripDaySchema,
      description: 'All trip days and their activities.',
    ),
  },
  required: [
    'title',
    'destination',
    'duration',
    'totalBudget',
    'currency',
    'days',
  ],
);

final tripPreviewCardItem = CatalogItem(
  name: 'TripPreviewCard',
  dataSchema: _tripSchema,
  widgetBuilder: (itemContext) {
    final json = itemContext.data as Map<String, Object?>;
    final trip = Trip.fromJson(json);
    final context = itemContext.buildContext;

    return TripPreviewCard(
      trip: trip,
      photoService: TripPhotoServiceScope.of(context),
      onViewDetails: (selectedTrip) {
        Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => TripDetailsScreen(trip: selectedTrip),
          ),
        );
      },
    );
  },
);
