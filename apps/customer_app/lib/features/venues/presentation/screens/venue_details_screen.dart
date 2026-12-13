import 'package:coworking_core/coworking_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../app/router.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../shared/widgets/venue_image.dart';

/// Displays a venue's image, category, description, location, and a button to
/// choose a room.
class VenueDetailsScreen extends StatelessWidget {
  final Venue venue;

  const VenueDetailsScreen({super.key, required this.venue});

  String _resolveCategoryName(BuildContext context) {
    final categories = context.select<CategoryCubit, List<Category>>(
      (cubit) => cubit.state.categories,
    );
    for (final category in categories) {
      if (category.id == venue.categoryId) {
        return category.name;
      }
    }
    return 'Workspace';
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final categoryName = _resolveCategoryName(context);
    final description = venue.description.trim().isNotEmpty
        ? venue.description.trim()
        : 'No description available.';
    final locationLabel =
        '${venue.latitude.toStringAsFixed(4)}, '
        '${venue.longitude.toStringAsFixed(4)}';

    return Scaffold(
      appBar: AppBar(title: Text(venue.name)),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    VenueImage(
                      imageUrl: venue.imageUrl,
                      width: double.infinity,
                      height: 210,
                      borderRadius: AppTheme.borderRadius,
                      semanticLabel: '${venue.name} photo',
                    ),
                    const SizedBox(height: 16),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: Text(
                        categoryName,
                        style: textTheme.bodySmall?.copyWith(
                          color: AppColors.primary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(venue.name, style: textTheme.headlineMedium),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        const Icon(
                          Icons.location_on_outlined,
                          size: 18,
                          color: AppColors.muted,
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            locationLabel,
                            style: textTheme.bodyMedium,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),
                    Text('About', style: textTheme.bodySmall),
                    const SizedBox(height: 6),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(
                          AppTheme.borderRadius,
                        ),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: Text(
                        description,
                        style: textTheme.bodyLarge?.copyWith(height: 1.5),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
              child: SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: () => Navigator.pushNamed(
                    context,
                    AppRoutes.roomPlan,
                    arguments: venue,
                  ),
                  child: const Text('Choose a room'),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
