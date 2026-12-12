import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';

/// Compact date selector that opens a calendar picker when tapped, with
/// previous/next day step buttons.
class DateSelector extends StatelessWidget {
  final DateTime selectedDate;
  final ValueChanged<DateTime> onDateSelected;

  const DateSelector({
    super.key,
    required this.selectedDate,
    required this.onDateSelected,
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

  DateTime _normalize(DateTime date) =>
      DateTime(date.year, date.month, date.day);

  bool _isSameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  String _formatDate(DateTime date) {
    final today = _normalize(DateTime.now());
    final weekday = _weekdays[date.weekday - 1];
    final month = _months[date.month - 1];
    final formatted = '$weekday, ${date.day} $month ${date.year}';
    return _isSameDay(date, today) ? 'Today · $formatted' : formatted;
  }

  Future<void> _pickDate(BuildContext context) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: selectedDate,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );
    if (picked == null) return;
    onDateSelected(_normalize(picked));
  }

  @override
  Widget build(BuildContext context) {
    final normalized = _normalize(selectedDate);
    final textTheme = Theme.of(context).textTheme;
    final label = _formatDate(normalized);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Container(
        height: 52,
        decoration: BoxDecoration(
          color: AppColors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.stone),
        ),
        child: Row(
          children: [
            IconButton(
              onPressed: () =>
                  onDateSelected(normalized.subtract(const Duration(days: 1))),
              icon: const Icon(Icons.chevron_left),
              color: AppColors.spruce,
              tooltip: 'Previous day',
            ),
            Expanded(
              child: Semantics(
                button: true,
                label: 'Selected date: $label. Tap to choose a date.',
                child: InkWell(
                  onTap: () => _pickDate(context),
                  borderRadius: BorderRadius.circular(12),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(
                        Icons.calendar_today_outlined,
                        size: 18,
                        color: AppColors.spruce,
                      ),
                      const SizedBox(width: 8),
                      Flexible(
                        child: Text(
                          label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: textTheme.titleMedium?.copyWith(fontSize: 15),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            IconButton(
              onPressed: () =>
                  onDateSelected(normalized.add(const Duration(days: 1))),
              icon: const Icon(Icons.chevron_right),
              color: AppColors.spruce,
              tooltip: 'Next day',
            ),
          ],
        ),
      ),
    );
  }
}
