import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';

/// Horizontal date selector for picking a day in the vendor bookings schedule.
class DateSelector extends StatelessWidget {
  final DateTime selectedDate;
  final ValueChanged<DateTime> onDateSelected;
  final int dayCount;

  const DateSelector({
    super.key,
    required this.selectedDate,
    required this.onDateSelected,
    this.dayCount = 14,
  });

  static const List<String> _weekdays = [
    'Mon',
    'Tue',
    'Wed',
    'Thu',
    'Fri',
    'Sat',
    'Sun',
  ];

  static const List<String> _months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];

  bool _isSameDay(DateTime a, DateTime b) {
    return a.year == b.year && a.month == b.month && a.day == b.day;
  }

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final textTheme = Theme.of(context).textTheme;

    return SizedBox(
      height: 76,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        itemCount: dayCount,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final date = today.add(Duration(days: index));
          final isSelected = _isSameDay(date, selectedDate);
          final weekdayLabel =
              index == 0 ? 'Today' : _weekdays[date.weekday - 1];
          final dateLabel = '${date.day} ${_months[date.month - 1]}';

          return Semantics(
            button: true,
            selected: isSelected,
            label: '$weekdayLabel, $dateLabel',
            child: InkWell(
              onTap: () => onDateSelected(date),
              borderRadius: BorderRadius.circular(12),
              child: Container(
                width: 68,
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
                decoration: BoxDecoration(
                  color: isSelected ? AppColors.spruce : AppColors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: isSelected ? AppColors.spruce : AppColors.stone,
                  ),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      weekdayLabel,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.labelMedium?.copyWith(
                        fontSize: 12,
                        color: isSelected ? AppColors.white : AppColors.slate,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      dateLabel,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.labelLarge?.copyWith(
                        fontSize: 13,
                        color: isSelected ? AppColors.white : AppColors.slate,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
