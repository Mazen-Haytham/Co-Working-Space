import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';

/// Pill-shaped time slot chip with free, selected, and unavailable states.
class TimeSlotChip extends StatelessWidget {
  final String label;
  final bool isSelected;
  final bool isAvailable;
  final VoidCallback? onTap;

  const TimeSlotChip({
    super.key,
    required this.label,
    required this.isSelected,
    required this.isAvailable,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    final Color backgroundColor;
    final Color textColor;
    final List<BoxShadow>? shadows;
    final BoxBorder? border;

    if (!isAvailable) {
      backgroundColor = AppColors.slotUnavailable;
      textColor = AppColors.slotUnavailableText;
      shadows = null;
      border = null;
    } else if (isSelected) {
      backgroundColor = AppColors.surface;
      textColor = AppColors.ink;
      shadows = AppTheme.strongShadow;
      border = Border.all(color: AppColors.periwinkle, width: 2);
    } else {
      backgroundColor = AppColors.surface;
      textColor = AppColors.ink;
      shadows = AppTheme.softShadow;
      border = null;
    }

    return Semantics(
      button: true,
      enabled: isAvailable,
      selected: isSelected,
      label: isAvailable ? label : '$label, unavailable',
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 140),
        decoration: BoxDecoration(
          color: backgroundColor,
          borderRadius: BorderRadius.circular(999),
          border: border,
          boxShadow: shadows,
        ),
        child: Material(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(999),
          child: InkWell(
            onTap: isAvailable ? onTap : null,
            borderRadius: BorderRadius.circular(999),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minWidth: 84, minHeight: 48),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 12,
                ),
                child: Center(
                  widthFactor: 1,
                  child: ExcludeSemantics(
                    child: Text(
                      label,
                      style: textTheme.bodyLarge?.copyWith(
                        color: textColor,
                        fontWeight: isSelected
                            ? FontWeight.w700
                            : FontWeight.w500,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
