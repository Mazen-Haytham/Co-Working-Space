import 'package:coworking_core/coworking_core.dart';
import 'package:flutter/material.dart';

import 'room_table.dart';

/// Displays rooms as [RoomTable] widgets arranged in two vertical columns,
/// alternating left and right by index.
class RoomPlan extends StatelessWidget {
  final List<Room> rooms;
  final String? selectedRoomId;
  final ValueChanged<Room> onRoomSelected;

  const RoomPlan({
    super.key,
    required this.rooms,
    required this.selectedRoomId,
    required this.onRoomSelected,
  });

  @override
  Widget build(BuildContext context) {
    final leftRooms = <Room>[];
    final rightRooms = <Room>[];

    for (var i = 0; i < rooms.length; i++) {
      if (i.isEven) {
        leftRooms.add(rooms[i]);
      } else {
        rightRooms.add(rooms[i]);
      }
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: _RoomColumn(
              rooms: leftRooms,
              selectedRoomId: selectedRoomId,
              onRoomSelected: onRoomSelected,
            ),
          ),
          const SizedBox(width: 24),
          Expanded(
            child: _RoomColumn(
              rooms: rightRooms,
              selectedRoomId: selectedRoomId,
              onRoomSelected: onRoomSelected,
            ),
          ),
        ],
      ),
    );
  }
}

class _RoomColumn extends StatelessWidget {
  final List<Room> rooms;
  final String? selectedRoomId;
  final ValueChanged<Room> onRoomSelected;

  const _RoomColumn({
    required this.rooms,
    required this.selectedRoomId,
    required this.onRoomSelected,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        for (var i = 0; i < rooms.length; i++) ...[
          if (i > 0) const SizedBox(height: 16),
          RoomTable(
            room: rooms[i],
            isSelected: rooms[i].id == selectedRoomId,
            onTap: () => onRoomSelected(rooms[i]),
          ),
        ],
      ],
    );
  }
}
