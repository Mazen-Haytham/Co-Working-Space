import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';

class RoomDraft {
  final TextEditingController nameController;
  int seats;

  RoomDraft({String name = '', this.seats = 1})
    : nameController = TextEditingController(text: name);

  void dispose() {
    nameController.dispose();
  }
}

class RoomEditor extends StatefulWidget {
  final List<RoomDraft> rooms;
  final ValueChanged<List<RoomDraft>> onChanged;

  const RoomEditor({super.key, required this.rooms, required this.onChanged});

  @override
  State<RoomEditor> createState() => _RoomEditorState();
}

class _RoomEditorState extends State<RoomEditor> {
  @override
  void dispose() {
    for (final room in widget.rooms) {
      room.dispose();
    }
    super.dispose();
  }

  void _addRoom() {
    setState(() {
      widget.rooms.add(RoomDraft());
    });
    widget.onChanged(List<RoomDraft>.from(widget.rooms));
  }

  void _removeRoom(int index) {
    setState(() {
      widget.rooms[index].dispose();
      widget.rooms.removeAt(index);
    });
    widget.onChanged(List<RoomDraft>.from(widget.rooms));
  }

  void _notifyChanged() {
    widget.onChanged(List<RoomDraft>.from(widget.rooms));
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (widget.rooms.isEmpty)
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.stone),
            ),
            child: const Text('No rooms added yet'),
          )
        else
          for (var index = 0; index < widget.rooms.length; index++)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.stone),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: TextFormField(
                            controller: widget.rooms[index].nameController,
                            decoration: const InputDecoration(
                              labelText: 'Room name',
                              hintText: 'e.g. Conference Room A',
                            ),
                            onChanged: (_) => _notifyChanged(),
                            validator: (value) {
                              if (value == null || value.trim().isEmpty) {
                                return 'Please enter a room name';
                              }
                              return null;
                            },
                          ),
                        ),
                        IconButton(
                          onPressed: () => _removeRoom(index),
                          icon: const Icon(Icons.delete_outline),
                          color: AppColors.brick,
                          tooltip: 'Remove room',
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('Seats'),
                        Row(
                          children: [
                            IconButton(
                              onPressed: widget.rooms[index].seats <= 1
                                  ? null
                                  : () {
                                      setState(() {
                                        widget.rooms[index].seats--;
                                      });
                                      _notifyChanged();
                                    },
                              icon: const Icon(Icons.remove_circle_outline),
                            ),
                            SizedBox(
                              width: 32,
                              child: Text(
                                '${widget.rooms[index].seats}',
                                textAlign: TextAlign.center,
                              ),
                            ),
                            IconButton(
                              onPressed: widget.rooms[index].seats >= 6
                                  ? null
                                  : () {
                                      setState(() {
                                        widget.rooms[index].seats++;
                                      });
                                      _notifyChanged();
                                    },
                              icon: const Icon(Icons.add_circle_outline),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
        OutlinedButton.icon(
          onPressed: _addRoom,
          icon: const Icon(Icons.add),
          label: const Text('Add room'),
        ),
      ],
    );
  }
}
