import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../models/trip.dart';

class TripPhotoAttributionRow extends StatelessWidget {
  const TripPhotoAttributionRow({super.key, required this.attributions});

  final List<TripPhotoAttribution> attributions;

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme.labelSmall;
    return Wrap(
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 4,
      children: [
        Text('Google Maps', style: style),
        for (final attribution in attributions)
          _AttributionLink(attribution: attribution, style: style),
      ],
    );
  }
}

class _AttributionLink extends StatelessWidget {
  const _AttributionLink({required this.attribution, required this.style});

  final TripPhotoAttribution attribution;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) {
    final uri = Uri.tryParse(attribution.uri ?? '');
    if (uri == null ||
        uri.scheme != 'https' ||
        attribution.displayName.isEmpty) {
      return Text(attribution.displayName, style: style);
    }

    return InkWell(
      onTap: () async {
        await launchUrl(uri, mode: LaunchMode.externalApplication);
      },
      child: Text(
        attribution.displayName,
        style: style?.copyWith(decoration: TextDecoration.underline),
      ),
    );
  }
}
