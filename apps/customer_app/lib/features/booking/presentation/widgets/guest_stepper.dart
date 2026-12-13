import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';

/// Guest-count stepper matching Figure 4: a periwinkle `"<n> +"` pill paired
/// with a round grey `"-"` button.
class GuestStepper extends StatelessWidget {
  final int count;
  final int min;
  final int max;
  final ValueChanged<int> onChanged;

  const GuestStepper({
    super.key,
    required this.count,
    this.min = 1,
    required this.max,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final canDecrement = count > min;
    final canIncrement = count < max;
    final textTheme = Theme.of(context).textTheme;
    final guestWord = count == 1 ? 'guest' : 'guests';

    return Semantics(
      value: '$count $guestWord',
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Semantics(
            button: true,
            enabled: canIncrement,
            label: 'Increase guests, $count selected',
            child: Material(
              color: canIncrement
                  ? AppColors.periwinkle
                  : AppColors.periwinkle.withValues(alpha: 0.65),
              borderRadius: BorderRadius.circular(999),
              child: InkWell(
                onTap: canIncrement ? () => onChanged(count + 1) : null,
                borderRadius: BorderRadius.circular(999),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(
                    minWidth: 84,
                    minHeight: 48,
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 18,
                      vertical: 12,
                    ),
                    child: Center(
                      child: ExcludeSemantics(
                        child: Text(
                          '$count  +',
                          style: textTheme.bodyLarge?.copyWith(
                            color: AppColors.surface,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Semantics(
            button: true,
            enabled: canDecrement,
            label: 'Decrease guests',
            child: Material(
              color: canDecrement
                  ? AppColors.stepperMinus
                  : AppColors.stepperMinus.withValues(alpha: 0.5),
              shape: const CircleBorder(),
              child: InkWell(
                onTap: canDecrement ? () => onChanged(count - 1) : null,
                customBorder: const CircleBorder(),
                child: const SizedBox(
                  width: 48,
                  height: 48,
                  child: Center(
                    child: Icon(
                      Icons.remove_rounded,
                      size: 20,
                      color: AppColors.ink,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
