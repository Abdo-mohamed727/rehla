import 'package:flutter/material.dart';

import '../models/trip.dart';
import '../widgets/trip_photo_attribution.dart';

class TripDetailsScreen extends StatelessWidget {
  const TripDetailsScreen({super.key, required this.trip});

  final Trip trip;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Trip details')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _tripImage(context, trip.coverImageUrl, height: 210),
          if (trip.coverImageUrl != null) ...[
            const SizedBox(height: 6),
            TripPhotoAttributionRow(attributions: trip.coverImageAttributions),
          ],
          const SizedBox(height: 16),
          Text(trip.title, style: Theme.of(context).textTheme.headlineSmall),
          const SizedBox(height: 4),
          Text(
            trip.destination,
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 10,
            runSpacing: 8,
            children: [
              Chip(
                avatar: const Icon(Icons.calendar_month_outlined, size: 18),
                label: Text('${trip.duration} days'),
              ),
              Chip(
                avatar: const Icon(
                  Icons.account_balance_wallet_outlined,
                  size: 18,
                ),
                label: Text('${trip.totalBudget} ${trip.currency}'),
              ),
            ],
          ),
          const SizedBox(height: 16),
          for (final day in trip.days) ...[
            _DayCard(day: day),
            const SizedBox(height: 12),
          ],
        ],
      ),
    );
  }
}

class _DayCard extends StatelessWidget {
  const _DayCard({required this.day});

  final TripDay day;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Day ${day.dayNumber} · ${day.title}',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 12),
            for (var index = 0; index < day.activities.length; index++) ...[
              _ActivityTile(activity: day.activities[index]),
              if (index < day.activities.length - 1)
                Divider(height: 24, color: colors.outlineVariant),
            ],
          ],
        ),
      ),
    );
  }
}

class _ActivityTile extends StatelessWidget {
  const _ActivityTile({required this.activity});

  final Activity activity;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              activity.time,
              style: Theme.of(context).textTheme.labelLarge?.copyWith(
                color: colors.primary,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    activity.title,
                    style: Theme.of(context).textTheme.titleSmall,
                  ),
                  const SizedBox(height: 4),
                  Text(activity.description),
                  if (activity.location case final location?
                      when location.isNotEmpty) ...[
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        Icon(
                          Icons.location_on_outlined,
                          size: 16,
                          color: colors.onSurfaceVariant,
                        ),
                        const SizedBox(width: 4),
                        Expanded(child: Text(location)),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
        if (activity.imageUrl case final imageUrl?
            when imageUrl.isNotEmpty) ...[
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: _activityImage(context, imageUrl),
          ),
          const SizedBox(height: 4),
          TripPhotoAttributionRow(attributions: activity.imageAttributions),
        ],
      ],
    );
  }
}

Widget _tripImage(BuildContext context, String? url, {required double height}) {
  final colors = Theme.of(context).colorScheme;
  final fallback = Container(
    height: height,
    decoration: BoxDecoration(
      color: colors.secondaryContainer,
      borderRadius: BorderRadius.circular(16),
    ),
    alignment: Alignment.center,
    child: Icon(
      Icons.landscape_outlined,
      size: 48,
      color: colors.onSecondaryContainer,
    ),
  );
  if (url == null || url.isEmpty) return fallback;
  return ClipRRect(
    borderRadius: BorderRadius.circular(16),
    child: Image.network(
      url,
      height: height,
      width: double.infinity,
      fit: BoxFit.cover,
      loadingBuilder: (context, child, progress) =>
          progress == null ? child : fallback,
      errorBuilder: (context, error, stackTrace) => fallback,
    ),
  );
}

Widget _activityImage(BuildContext context, String url) {
  final colors = Theme.of(context).colorScheme;
  final fallback = Container(
    height: 150,
    width: double.infinity,
    color: colors.secondaryContainer,
    alignment: Alignment.center,
    child: Icon(
      Icons.image_not_supported_outlined,
      color: colors.onSecondaryContainer,
    ),
  );
  return Image.network(
    url,
    height: 150,
    width: double.infinity,
    fit: BoxFit.cover,
    loadingBuilder: (context, child, progress) =>
        progress == null ? child : fallback,
    errorBuilder: (context, error, stackTrace) => fallback,
  );
}
