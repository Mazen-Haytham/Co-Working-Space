import 'package:coworking_core/coworking_core.dart';
import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';

/// Displays one room's name/capacity on the left and its 5 time slots (09:00–17:00)
/// on the right, highlighting booked slots with Marigold (#F2B32C).
class RoomSlotRow extends StatelessWidget {
  final Room room;
  final List<TimeSlot> timeSlots;
  final Map<String, int> bookedSeatsBySlotId;

  const RoomSlotRow({
    super.key,
    required this.room,
    required this.timeSlots,
    required this.bookedSeatsBySlotId,
  });

  static const List<TimeSlot> _defaultSlots = [
    TimeSlot(
      id: 'slot_09_00',
      startTime: '09:00',
      endTime: '11:00',
      label: '09:00',
    ),
    TimeSlot(
      id: 'slot_11_00',
      startTime: '11:00',
      endTime: '13:00',
      label: '11:00',
    ),
    TimeSlot(
      id: 'slot_13_00',
      startTime: '13:00',
      endTime: '15:00',
      label: '13:00',
    ),
    TimeSlot(
      id: 'slot_15_00',
      startTime: '15:00',
      endTime: '17:00',
      label: '15:00',
    ),
    TimeSlot(
      id: 'slot_17_00',
      startTime: '17:00',
      endTime: '19:00',
      label: '17:00',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final slots = timeSlots.isNotEmpty ? timeSlots : _defaultSlots;

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.stone),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          SizedBox(
            width: 88,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  room.name,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.titleMedium?.copyWith(fontSize: 14),
                ),
                const SizedBox(height: 2),
                Text(
                  '${room.seatsNumber} seats',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.bodyMedium?.copyWith(fontSize: 12),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Row(
              children: [
                for (var i = 0; i < slots.length; i++) ...[
                  if (i > 0) const SizedBox(width: 4),
                  Expanded(
                    child: _SlotBlock(
                      roomName: room.name,
                      slot: slots[i],
                      bookedSeats: bookedSeatsBySlotId[slots[i].id] ?? 0,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SlotBlock extends StatelessWidget {
  final String roomName;
  final TimeSlot slot;
  final int bookedSeats;

  const _SlotBlock({
    required this.roomName,
    required this.slot,
    required this.bookedSeats,
  });

  @override
  Widget build(BuildContext context) {
    final isBooked = bookedSeats > 0;
    final seatWord = bookedSeats == 1 ? 'seat' : 'seats';
    final semanticLabel = isBooked
        ? '$roomName, ${slot.label}, booked, $bookedSeats $seatWord'
        : '$roomName, ${slot.label}, free';

    return Semantics(
      label: semanticLabel,
      child: ExcludeSemantics(
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 8),
          decoration: BoxDecoration(
            color: isBooked ? AppColors.marigold : AppColors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: isBooked ? AppColors.marigold : AppColors.stone,
            ),
          ),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  slot.label,
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: AppColors.slate,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  isBooked ? '$bookedSeats' : 'Free',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: isBooked ? FontWeight.w700 : FontWeight.w500,
                    color: AppColors.slate,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
