import 'package:flutter/material.dart';

import '../models/trip.dart';
import '../services/trip_photo_service.dart';
import 'trip_photo_attribution.dart';

class TripPreviewCard extends StatefulWidget {
  const TripPreviewCard({
    super.key,
    required this.trip,
    required this.photoService,
    required this.onViewDetails,
  });

  final Trip trip;
  final TripPhotoService photoService;
  final ValueChanged<Trip> onViewDetails;

  @override
  State<TripPreviewCard> createState() => _TripPreviewCardState();
}

class _TripPreviewCardState extends State<TripPreviewCard> {
  late Future<Trip> _tripWithPhotos;

  @override
  void initState() {
    super.initState();
    _tripWithPhotos = widget.photoService.enrichTrip(widget.trip);
  }

  @override
  void didUpdateWidget(covariant TripPreviewCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.trip != widget.trip ||
        oldWidget.photoService != widget.photoService) {
      _tripWithPhotos = widget.photoService.enrichTrip(widget.trip);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return FutureBuilder<Trip>(
      future: _tripWithPhotos,
      builder: (context, snapshot) {
        final displayTrip = snapshot.data ?? widget.trip;
        final isLoadingPhotos =
            snapshot.connectionState == ConnectionState.waiting;
        return Card(
          clipBehavior: Clip.antiAlias,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _tripImage(context, displayTrip.coverImageUrl, height: 190),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      displayTrip.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      displayTrip.destination,
                      style: Theme.of(context).textTheme.bodyLarge
                          ?.copyWith(color: colors.onSurfaceVariant),
                    ),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 16,
                      runSpacing: 8,
                      children: [
                        _SummaryLabel(
                          icon: Icons.calendar_month_outlined,
                          text: '${displayTrip.duration} days',
                        ),
                        _SummaryLabel(
                          icon: Icons.account_balance_wallet_outlined,
                          text:
                              '${displayTrip.totalBudget} ${displayTrip.currency}',
                        ),
                      ],
                    ),
                    if (displayTrip.coverImageUrl != null) ...[
                      const SizedBox(height: 8),
                      TripPhotoAttributionRow(
                        attributions: displayTrip.coverImageAttributions,
                      ),
                    ],
                    if (snapshot.hasError) ...[
                      const SizedBox(height: 8),
                      Text(
                        'Photos are unavailable right now.',
                        style: Theme.of(context).textTheme.bodySmall
                            ?.copyWith(color: colors.onSurfaceVariant),
                      ),
                    ],
                    const SizedBox(height: 12),
                    Align(
                      alignment: AlignmentDirectional.centerEnd,
                      child: FilledButton.icon(
                        onPressed: isLoadingPhotos
                            ? null
                            : () => widget.onViewDetails(displayTrip),
                        icon: isLoadingPhotos
                            ? const SizedBox.square(
                                dimension: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : const Icon(Icons.arrow_forward_rounded),
                        label: Text(
                          isLoadingPhotos
                              ? 'Loading photos...'
                              : 'View Details',
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

Widget _tripImage(BuildContext context, String? url, {required double height}) {
  final colors = Theme.of(context).colorScheme;
  final fallback = Container(
    height: height,
    color: colors.secondaryContainer,
    alignment: Alignment.center,
    child: Icon(
      Icons.landscape_outlined,
      size: 44,
      color: colors.onSecondaryContainer,
    ),
  );
  if (url == null || url.isEmpty) return fallback;

  return Image.network(
    url,
    height: height,
    width: double.infinity,
    fit: BoxFit.cover,
    loadingBuilder: (context, child, progress) =>
        progress == null ? child : fallback,
    errorBuilder: (context, error, stackTrace) => fallback,
  );
}

class _SummaryLabel extends StatelessWidget {
  const _SummaryLabel({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [Icon(icon, size: 18), const SizedBox(width: 6), Text(text)],
    );
  }
}
