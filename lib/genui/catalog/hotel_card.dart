import 'package:flutter/material.dart';

class HotelCard extends StatelessWidget {
  const HotelCard({
    super.key,
    required this.name,
    required this.pricePerNight,
    required this.currency,
    required this.rating,
  }) : assert(rating >= 0 && rating <= 5);

  final String name;
  final num pricePerNight;
  final String currency;
  final double rating;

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
              name,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Icon(Icons.star, color: colors.tertiary, size: 20),
                const SizedBox(width: 4),
                Text(rating.toStringAsFixed(1)),
              ],
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 4,
              children: [
                Text('$pricePerNight $currency / night'),
                Text(
                  'approx.',
                  style: TextStyle(color: colors.onSurfaceVariant),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
