import 'package:coworking_core/coworking_core.dart';
import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';

class VenueCard extends StatelessWidget {
  final Venue venue;
  final String roomCountLabel;
  final VoidCallback? onTap;

  const VenueCard({
    super.key,
    required this.venue,
    required this.roomCountLabel,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Material(
      color: AppColors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: const BorderSide(color: AppColors.stone),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AspectRatio(
              aspectRatio: 16 / 9,
              child: venue.imageUrl.isEmpty
                  ? const _VenueImagePlaceholder()
                  : Image.network(
                      venue.imageUrl,
                      fit: BoxFit.cover,
                      loadingBuilder: (context, child, loadingProgress) {
                        if (loadingProgress == null) return child;
                        return const _VenueImageLoading();
                      },
                      errorBuilder: (_, _, _) => const _VenueImagePlaceholder(),
                    ),
            ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(venue.name, style: textTheme.titleLarge),
                  const SizedBox(height: 6),
                  Text(roomCountLabel, style: textTheme.bodyMedium),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _VenueImageLoading extends StatelessWidget {
  const _VenueImageLoading();

  @override
  Widget build(BuildContext context) {
    return const ColoredBox(
      color: AppColors.mist,
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircularProgressIndicator(strokeWidth: 2, color: AppColors.spruce),
            SizedBox(height: 8),
            Text(
              'Loading image...',
              style: TextStyle(color: AppColors.slate, fontSize: 13),
            ),
          ],
        ),
      ),
    );
  }
}

class _VenueImagePlaceholder extends StatelessWidget {
  const _VenueImagePlaceholder();

  @override
  Widget build(BuildContext context) {
    return const ColoredBox(
      color: AppColors.mist,
      child: Center(
        child: Icon(Icons.business_outlined, size: 40, color: AppColors.spruce),
      ),
    );
  }
}
