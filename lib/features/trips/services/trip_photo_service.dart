import 'package:cloud_functions/cloud_functions.dart';
import 'package:flutter/widgets.dart';

import '../models/trip.dart';

abstract interface class TripPhotoService {
  Future<Trip> enrichTrip(Trip trip);
}

class FirebaseTripPhotoService implements TripPhotoService {
  const FirebaseTripPhotoService({this._functions});

  final FirebaseFunctions? _functions;

  FirebaseFunctions get _client =>
      _functions ?? FirebaseFunctions.instanceFor(region: 'us-central1');

  @override
  Future<Trip> enrichTrip(Trip trip) async {
    final callable = _client.httpsCallable(
      'enrichTripPhotos',
      options: HttpsCallableOptions(timeout: const Duration(seconds: 120)),
    );
    final result = await callable.call<Object?>({'trip': trip.toJson()});
    final response = _jsonObject(result.data, 'response');
    final cover = response['cover'] == null
        ? null
        : _photoData(response['cover']);
    final photoResults = _requiredList(response, 'activities');

    final days = trip.days.toList();
    for (final value in photoResults) {
      final photo = _jsonObject(value, 'activity photo');
      final dayIndex = _requiredIndex(photo, 'dayIndex');
      final activityIndex = _requiredIndex(photo, 'activityIndex');
      if (dayIndex >= days.length ||
          activityIndex >= days[dayIndex].activities.length) {
        throw const FormatException(
          'The photo service returned an invalid activity index.',
        );
      }

      final activities = days[dayIndex].activities.toList();
      activities[activityIndex] = activities[activityIndex].copyWith(
        imageUrl: _requiredString(photo, 'imageUrl'),
        imageAttributions: _readAttributions(photo['attributions']),
      );
      days[dayIndex] = days[dayIndex].copyWith(activities: activities);
    }

    return trip.copyWith(
      days: days,
      coverImageUrl: cover?.imageUrl,
      coverImageAttributions: cover?.attributions,
    );
  }

  static _PhotoData _photoData(Object? value) {
    final json = _jsonObject(value, 'photo');
    return _PhotoData(
      imageUrl: _requiredString(json, 'imageUrl'),
      attributions: _readAttributions(json['attributions']),
    );
  }
}

class TripPhotoServiceScope extends InheritedWidget {
  const TripPhotoServiceScope({
    super.key,
    required this.service,
    required super.child,
  });

  final TripPhotoService service;

  static TripPhotoService of(BuildContext context) {
    final scope = context
        .dependOnInheritedWidgetOfExactType<TripPhotoServiceScope>();
    if (scope == null) {
      throw FlutterError(
        'TripPhotoServiceScope.of() called without a '
        'TripPhotoServiceScope ancestor.',
      );
    }
    return scope.service;
  }

  @override
  bool updateShouldNotify(TripPhotoServiceScope oldWidget) =>
      service != oldWidget.service;
}

class _PhotoData {
  const _PhotoData({required this.imageUrl, required this.attributions});

  final String imageUrl;
  final List<TripPhotoAttribution> attributions;
}

List<TripPhotoAttribution> _readAttributions(Object? value) {
  if (value == null) return const [];
  if (value is! List<Object?>) {
    throw const FormatException('Expected photo attributions to be a list.');
  }
  return value
      .map(
        (item) => TripPhotoAttribution.fromJson(
          _jsonObject(item, 'photo attribution'),
        ),
      )
      .toList();
}

Map<String, Object?> _jsonObject(Object? value, String field) {
  if (value is! Map) {
    throw FormatException('Expected $field to be an object.');
  }
  final result = <String, Object?>{};
  for (final entry in value.entries) {
    if (entry.key is! String) {
      throw FormatException('Expected $field keys to be strings.');
    }
    result[entry.key as String] = entry.value;
  }
  return result;
}

List<Object?> _requiredList(Map<String, Object?> json, String key) {
  final value = json[key];
  if (value is! List<Object?>) {
    throw FormatException('Expected "$key" to be a list.');
  }
  return value;
}

String _requiredString(Map<String, Object?> json, String key) {
  final value = json[key];
  if (value is! String) {
    throw FormatException('Expected "$key" to be a string.');
  }
  return value;
}

int _requiredIndex(Map<String, Object?> json, String key) {
  final value = json[key];
  if (value is! int || value < 0) {
    throw FormatException('Expected "$key" to be a non-negative integer.');
  }
  return value;
}
