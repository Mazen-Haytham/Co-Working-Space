import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../shared/widgets/app_primary_button.dart';
import '../../../rooms/data/models/room.dart';
import '../../../rooms/logic/room_cubit.dart';
import '../../data/models/venue.dart';
import '../../logic/venue_cubit.dart';
import '../widgets/location_capture_tile.dart';
import '../widgets/room_editor.dart';
import '../widgets/time_slots_preview.dart';
import '../widgets/venue_image_picker.dart';

class AddVenueScreen extends StatefulWidget {
  final String categoryId;

  const AddVenueScreen({super.key, required this.categoryId});

  @override
  State<AddVenueScreen> createState() => _AddVenueScreenState();
}

class _AddVenueScreenState extends State<AddVenueScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _descriptionController = TextEditingController();

  final List<RoomDraft> _rooms = [];
  double? _latitude;
  double? _longitude;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    context.read<VenueCubit>().clearSelectedImage();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  void _showMessage(String message, {bool isError = true}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? AppColors.brick : null,
      ),
    );
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final venueCubit = context.read<VenueCubit>();
    if (venueCubit.state.selectedImage == null) {
      _showMessage('Please select a venue image.');
      return;
    }
    if (_latitude == null || _longitude == null) {
      _showMessage('Please capture the venue location.');
      return;
    }
    if (_rooms.isEmpty) {
      _showMessage('Please add at least one room.');
      return;
    }

    setState(() => _isSaving = true);
    final roomCubit = context.read<RoomCubit>();

    try {
      final venue = await venueCubit.createVenue(
        Venue(
          id: '',
          name: _nameController.text.trim(),
          description: _descriptionController.text.trim(),
          imageUrl: '',
          categoryId: widget.categoryId,
          latitude: _latitude!,
          longitude: _longitude!,
        ),
      );

      if (!mounted) return;
      if (venue == null) {
        _showMessage(
          venueCubit.state.errorMessage ?? 'Failed to save the venue.',
        );
        return;
      }

      for (final roomDraft in _rooms) {
        await roomCubit.createRoom(
          Room(
            id: '',
            venueId: venue.id,
            name: roomDraft.nameController.text.trim(),
            type: 'Room',
            seatsNumber: roomDraft.seats,
          ),
        );

        if (!mounted) return;
        if (roomCubit.state.errorMessage != null) {
          await roomCubit.fetchAllRooms();
          if (!mounted) return;
          _showMessage(
            'The venue was saved, but one or more rooms could not be saved.',
          );
          Navigator.of(context).pop();
          return;
        }
      }

      Navigator.of(context).pop();
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  void _updateRooms(List<RoomDraft> rooms) {
    setState(() {
      _rooms
        ..clear()
        ..addAll(rooms);
    });
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Add venue')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
          children: [
            Text('Venue details', style: textTheme.titleLarge),
            const SizedBox(height: 12),
            TextFormField(
              controller: _nameController,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(
                labelText: 'Venue name',
                hintText: 'e.g. Downtown Workspace',
              ),
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return 'Please enter a venue name';
                }
                return null;
              },
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _descriptionController,
              minLines: 3,
              maxLines: 5,
              decoration: const InputDecoration(
                labelText: 'Description',
                hintText: 'Describe your workspace',
                alignLabelWithHint: true,
              ),
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return 'Please enter a description';
                }
                return null;
              },
            ),
            const SizedBox(height: 24),
            Text('Venue image', style: textTheme.titleLarge),
            const SizedBox(height: 12),
            const VenueImagePicker(),
            const SizedBox(height: 24),
            Text('Location', style: textTheme.titleLarge),
            const SizedBox(height: 12),
            LocationCaptureTile(
              latitude: _latitude,
              longitude: _longitude,
              onLocationSelected: (latitude, longitude) {
                setState(() {
                  _latitude = latitude;
                  _longitude = longitude;
                });
              },
            ),
            const SizedBox(height: 24),
            Text('Rooms', style: textTheme.titleLarge),
            const SizedBox(height: 12),
            RoomEditor(rooms: _rooms, onChanged: _updateRooms),
            const SizedBox(height: 24),
            Text('Booking time slots', style: textTheme.titleLarge),
            const SizedBox(height: 12),
            const TimeSlotsPreview(),
            const SizedBox(height: 24),
            AppPrimaryButton(
              label: 'Save venue',
              onPressed: _isSaving ? null : _submit,
              isLoading: _isSaving,
            ),
          ],
        ),
      ),
    );
  }
}
