import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rehla/features/trips/models/trip.dart';
import 'package:rehla/features/trips/screens/trip_details_screen.dart';
import 'package:rehla/features/trips/services/trip_photo_service.dart';
import 'package:rehla/features/trips/widgets/trip_preview_card.dart';

void main() {
  test('trip JSON preserves every day and activity', () {
    final trip = _sampleTrip();

    final restored = Trip.fromJson(trip.toJson());

    expect(restored.title, trip.title);
    expect(restored.days, hasLength(2));
    expect(restored.days.first.activities, hasLength(2));
    expect(restored.days.first.activities.first.location, 'Old Cairo');
    expect(restored.days.last.activities.single.title, 'Sunset walk');
  });

  test('missing optional image and location fields are supported', () {
    final trip = Trip.fromJson({
      'title': 'A short visit',
      'destination': 'Cairo',
      'duration': 1,
      'totalBudget': 100,
      'currency': 'EGP',
      'days': [
        {
          'dayNumber': 1,
          'title': 'Arrival',
          'activities': [
            {
              'time': '10:00',
              'title': 'Visit a museum',
              'description': 'Explore the exhibits.',
            },
          ],
        },
      ],
    });

    expect(trip.coverImageUrl, isNull);
    expect(trip.days.single.activities.single.location, isNull);
    expect(trip.days.single.activities.single.imageUrl, isNull);
  });

  testWidgets('preview opens details with the complete original trip', (
    tester,
  ) async {
    final trip = _sampleTrip();
    Trip? navigatedTrip;
    tester.view.physicalSize = const Size(1000, 1800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: TripPreviewCard(
              trip: trip,
              photoService: _FakeTripPhotoService(trip),
              onViewDetails: (selectedTrip) {
                navigatedTrip = selectedTrip;
                Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => TripDetailsScreen(trip: selectedTrip),
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('A Cairo Weekend'), findsOneWidget);
    expect(find.text('Cairo, Egypt'), findsOneWidget);
    expect(find.text('View Details'), findsOneWidget);

    await tester.tap(find.text('View Details'));
    await tester.pumpAndSettle();

    expect(identical(navigatedTrip, trip), isTrue);
    expect(find.text('Day 1 · Historic Cairo'), findsOneWidget);
    expect(find.text('Explore the historic district.'), findsOneWidget);
    expect(find.text('Day 2 · Relaxed morning'), findsOneWidget);
    expect(find.text('Sunset walk'), findsOneWidget);
  });

  testWidgets('reused preview state does not carry data between trips', (
    tester,
  ) async {
    final firstTrip = _sampleTrip();
    final secondTrip = Trip(
      title: 'A Different Journey',
      destination: 'Alexandria, Egypt',
      duration: 1,
      totalBudget: 1800,
      currency: 'EGP',
      days: [
        TripDay(
          dayNumber: 1,
          title: 'By the sea',
          activities: [
            Activity(
              time: '10:00',
              title: 'Corniche stroll',
              description: 'Walk along the waterfront.',
            ),
          ],
        ),
      ],
    );

    Widget buildCard(Trip trip) => MaterialApp(
      home: Scaffold(
        body: TripPreviewCard(
          key: const ValueKey('reused-card'),
          trip: trip,
          photoService: _FakeTripPhotoService(trip),
          onViewDetails: (_) {},
        ),
      ),
    );

    await tester.pumpWidget(buildCard(firstTrip));
    await tester.pumpAndSettle();
    expect(find.text('A Cairo Weekend'), findsOneWidget);

    await tester.pumpWidget(buildCard(secondTrip));
    await tester.pumpAndSettle();

    expect(find.text('A Different Journey'), findsOneWidget);
    expect(find.text('A Cairo Weekend'), findsNothing);
    expect(find.text('Alexandria, Egypt'), findsOneWidget);
  });
}

Trip _sampleTrip() => Trip(
  title: 'A Cairo Weekend',
  destination: 'Cairo, Egypt',
  duration: 2,
  totalBudget: 4500,
  currency: 'EGP',
  days: [
    TripDay(
      dayNumber: 1,
      title: 'Historic Cairo',
      activities: [
        Activity(
          time: '09:00',
          title: 'Museum visit',
          description: 'Explore the historic district.',
          location: 'Old Cairo',
        ),
        Activity(
          time: '13:00',
          title: 'Local lunch',
          description: 'Try a nearby restaurant.',
        ),
      ],
    ),
    TripDay(
      dayNumber: 2,
      title: 'Relaxed morning',
      activities: [
        Activity(
          time: '17:00',
          title: 'Sunset walk',
          description: 'Take an evening walk.',
        ),
      ],
    ),
  ],
);

class _FakeTripPhotoService implements TripPhotoService {
  const _FakeTripPhotoService(this.result);

  final Trip result;

  @override
  Future<Trip> enrichTrip(Trip trip) async => result;
}
