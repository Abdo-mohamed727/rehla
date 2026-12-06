class Trip {
  Trip({
    required this.title,
    required this.destination,
    required this.duration,
    required this.totalBudget,
    required this.currency,
    required List<TripDay> days,
    this.coverImageUrl,
    List<TripPhotoAttribution> coverImageAttributions = const [],
  }) : days = List.unmodifiable(days),
       coverImageAttributions = List.unmodifiable(coverImageAttributions);

  final String title;
  final String destination;
  final int duration;
  final num totalBudget;
  final String currency;
  final List<TripDay> days;
  final String? coverImageUrl;
  final List<TripPhotoAttribution> coverImageAttributions;

  factory Trip.fromJson(Map<String, Object?> json) {
    return Trip(
      title: _requiredString(json, 'title'),
      destination: _requiredString(json, 'destination'),
      duration: _requiredInt(json, 'duration'),
      totalBudget: _requiredNumber(json, 'totalBudget'),
      currency: _requiredString(json, 'currency'),
      days: _requiredList(json, 'days')
          .map((value) => TripDay.fromJson(_jsonObject(value, 'days item')))
          .toList(),
      coverImageUrl: _optionalString(json, 'coverImageUrl'),
      coverImageAttributions: _optionalList(json, 'coverImageAttributions')
          .map(
            (value) => TripPhotoAttribution.fromJson(
              _jsonObject(value, 'coverImageAttributions item'),
            ),
          )
          .toList(),
    );
  }

  Map<String, Object?> toJson() => {
    'title': title,
    'destination': destination,
    'duration': duration,
    'totalBudget': totalBudget,
    'currency': currency,
    'days': days.map((day) => day.toJson()).toList(),
    if (coverImageUrl != null) 'coverImageUrl': coverImageUrl,
    if (coverImageAttributions.isNotEmpty)
      'coverImageAttributions': coverImageAttributions
          .map((attribution) => attribution.toJson())
          .toList(),
  };

  Trip copyWith({
    String? coverImageUrl,
    List<TripPhotoAttribution>? coverImageAttributions,
    List<TripDay>? days,
  }) {
    return Trip(
      title: title,
      destination: destination,
      duration: duration,
      totalBudget: totalBudget,
      currency: currency,
      days: days ?? this.days,
      coverImageUrl: coverImageUrl ?? this.coverImageUrl,
      coverImageAttributions:
          coverImageAttributions ?? this.coverImageAttributions,
    );
  }
}

class TripDay {
  TripDay({
    required this.dayNumber,
    required this.title,
    required List<Activity> activities,
  }) : activities = List.unmodifiable(activities);

  final int dayNumber;
  final String title;
  final List<Activity> activities;

  factory TripDay.fromJson(Map<String, Object?> json) {
    return TripDay(
      dayNumber: _requiredInt(json, 'dayNumber'),
      title: _requiredString(json, 'title'),
      activities: _requiredList(json, 'activities')
          .map(
            (value) => Activity.fromJson(_jsonObject(value, 'activities item')),
          )
          .toList(),
    );
  }

  Map<String, Object?> toJson() => {
    'dayNumber': dayNumber,
    'title': title,
    'activities': activities.map((activity) => activity.toJson()).toList(),
  };

  TripDay copyWith({List<Activity>? activities}) {
    return TripDay(
      dayNumber: dayNumber,
      title: title,
      activities: activities ?? this.activities,
    );
  }
}

class Activity {
  Activity({
    required this.time,
    required this.title,
    required this.description,
    this.location,
    this.imageUrl,
    List<TripPhotoAttribution> imageAttributions = const [],
  }) : imageAttributions = List.unmodifiable(imageAttributions);

  final String time;
  final String title;
  final String description;
  final String? location;
  final String? imageUrl;
  final List<TripPhotoAttribution> imageAttributions;

  factory Activity.fromJson(Map<String, Object?> json) {
    return Activity(
      time: _requiredString(json, 'time'),
      title: _requiredString(json, 'title'),
      description: _requiredString(json, 'description'),
      location: _optionalString(json, 'location'),
      imageUrl: _optionalString(json, 'imageUrl'),
      imageAttributions: _optionalList(json, 'imageAttributions')
          .map(
            (value) => TripPhotoAttribution.fromJson(
              _jsonObject(value, 'imageAttributions item'),
            ),
          )
          .toList(),
    );
  }

  Map<String, Object?> toJson() => {
    'time': time,
    'title': title,
    'description': description,
    if (location != null) 'location': location,
    if (imageUrl != null) 'imageUrl': imageUrl,
    if (imageAttributions.isNotEmpty)
      'imageAttributions': imageAttributions
          .map((attribution) => attribution.toJson())
          .toList(),
  };

  Activity copyWith({
    String? imageUrl,
    List<TripPhotoAttribution>? imageAttributions,
  }) {
    return Activity(
      time: time,
      title: title,
      description: description,
      location: location,
      imageUrl: imageUrl ?? this.imageUrl,
      imageAttributions: imageAttributions ?? this.imageAttributions,
    );
  }
}

class TripPhotoAttribution {
  const TripPhotoAttribution({required this.displayName, this.uri});

  final String displayName;
  final String? uri;

  factory TripPhotoAttribution.fromJson(Map<String, Object?> json) {
    return TripPhotoAttribution(
      displayName: _requiredString(json, 'displayName'),
      uri: _optionalString(json, 'uri'),
    );
  }

  Map<String, Object?> toJson() => {
    'displayName': displayName,
    if (uri != null) 'uri': uri,
  };
}

String _requiredString(Map<String, Object?> json, String key) {
  final value = json[key];
  if (value is! String) {
    throw FormatException('Expected "$key" to be a string.');
  }
  return value;
}

String? _optionalString(Map<String, Object?> json, String key) {
  final value = json[key];
  if (value == null) return null;
  if (value is! String) {
    throw FormatException('Expected "$key" to be a string or null.');
  }
  return value;
}

num _requiredNumber(Map<String, Object?> json, String key) {
  final value = json[key];
  if (value is! num || !value.isFinite) {
    throw FormatException('Expected "$key" to be a finite number.');
  }
  return value;
}

int _requiredInt(Map<String, Object?> json, String key) {
  final value = _requiredNumber(json, key);
  if (value != value.roundToDouble()) {
    throw FormatException('Expected "$key" to be an integer.');
  }
  return value.toInt();
}

List<Object?> _requiredList(Map<String, Object?> json, String key) {
  final value = json[key];
  if (value is! List<Object?>) {
    throw FormatException('Expected "$key" to be a list.');
  }
  return value;
}

List<Object?> _optionalList(Map<String, Object?> json, String key) {
  final value = json[key];
  if (value == null) return const [];
  if (value is! List<Object?>) {
    throw FormatException('Expected "$key" to be a list or null.');
  }
  return value;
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
