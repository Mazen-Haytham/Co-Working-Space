import 'package:coworking_core/coworking_core.dart';
import 'package:flutter/material.dart';

import 'time_slot_chip.dart';

/// Displays the sorted list of time slots as selectable chips, disabling
/// any slot whose ID is in [takenSlotIds].
class TimeSlotPicker extends StatelessWidget {
  final List<TimeSlot> timeSlots;
  final Set<String> takenSlotIds;
  final String? selectedSlotId;
  final ValueChanged<TimeSlot> onSlotSelected;

  const TimeSlotPicker({
    super.key,
    required this.timeSlots,
    required this.takenSlotIds,
    required this.selectedSlotId,
    required this.onSlotSelected,
  });

  @override
  Widget build(BuildContext context) {
    final sorted = List<TimeSlot>.from(timeSlots)
      ..sort((a, b) => a.startTime.compareTo(b.startTime));

    return Wrap(
      spacing: 12,
      runSpacing: 12,
      children: sorted.map((slot) {
        final isAvailable = !takenSlotIds.contains(slot.id);
        final isSelected = isAvailable && slot.id == selectedSlotId;
        final label = slot.label.trim().isNotEmpty
            ? slot.label
            : slot.startTime;

        return TimeSlotChip(
          label: label,
          isSelected: isSelected,
          isAvailable: isAvailable,
          onTap: isAvailable ? () => onSlotSelected(slot) : null,
        );
      }).toList(),
    );
  }
}
