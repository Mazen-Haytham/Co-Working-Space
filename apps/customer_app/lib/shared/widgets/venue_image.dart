import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';

/// Displays a venue's network image with rounded corners and a clean fallback
/// when the URL is empty or fails to load.
class VenueImage extends StatelessWidget {
  final String imageUrl;
  final double? width;
  final double? height;
  final double borderRadius;
  final String? semanticLabel;

  const VenueImage({
    super.key,
    required this.imageUrl,
    this.width,
    this.height,
    this.borderRadius = AppTheme.borderRadius,
    this.semanticLabel,
  });

  @override
  Widget build(BuildContext context) {
    final trimmed = imageUrl.trim();
    final radius = BorderRadius.circular(borderRadius);

    Widget buildFallback() {
      return Container(
        width: width,
        height: height,
        color: AppColors.border.withValues(alpha: 0.45),
        alignment: Alignment.center,
        child: const Icon(
          Icons.apartment_rounded,
          size: 36,
          color: AppColors.muted,
        ),
      );
    }

    if (trimmed.isEmpty) {
      return ClipRRect(
        borderRadius: radius,
        child: Semantics(
          label: semanticLabel ?? 'Venue photo placeholder',
          image: true,
          child: buildFallback(),
        ),
      );
    }

    return ClipRRect(
      borderRadius: radius,
      child: Image.network(
        trimmed,
        width: width,
        height: height,
        fit: BoxFit.cover,
        semanticLabel: semanticLabel,
        loadingBuilder: (context, child, loadingProgress) {
          if (loadingProgress == null) return child;
          return Container(
            width: width,
            height: height,
            color: AppColors.border.withValues(alpha: 0.3),
            alignment: Alignment.center,
            child: const SizedBox(
              width: 24,
              height: 24,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: AppColors.primary,
              ),
            ),
          );
        },
        errorBuilder: (context, error, stackTrace) => buildFallback(),
      ),
    );
  }
}
