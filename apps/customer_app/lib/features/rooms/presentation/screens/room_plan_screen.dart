import 'package:coworking_core/coworking_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../app/route_args.dart';
import '../../../../app/router.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../shared/widgets/state_views.dart';
import '../widgets/room_plan.dart';

/// Displays the venue's rooms in a two-column floor plan and lets the user
/// select one before continuing to the booking form.
class RoomPlanScreen extends StatelessWidget {
  final Venue venue;

  const RoomPlanScreen({super.key, required this.venue});

  @override
  Widget build(BuildContext context) {
    return BlocProvider<RoomCubit>(
      create: (_) => RoomCubit(RoomRepository())..fetchRoomsByVenue(venue.id),
      child: _RoomPlanView(venue: venue),
    );
  }
}

class _RoomPlanView extends StatefulWidget {
  final Venue venue;

  const _RoomPlanView({required this.venue});

  @override
  State<_RoomPlanView> createState() => _RoomPlanViewState();
}

class _RoomPlanViewState extends State<_RoomPlanView> {
  Room? _selectedRoom;

  void _continueToBooking() {
    final room = _selectedRoom;
    if (room == null) return;
    Navigator.pushNamed(
      context,
      AppRoutes.booking,
      arguments: BookingArgs(venue: widget.venue, room: room),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(widget.venue.name)),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: BlocBuilder<RoomCubit, RoomState>(
                builder: (context, state) {
                  if (state.isLoading && state.rooms.isEmpty) {
                    return const AppLoadingView(message: 'Loading rooms...');
                  }

                  if (state.errorMessage != null &&
                      state.rooms.isEmpty &&
                      !state.isLoading) {
                    return AppErrorView(
                      message: state.errorMessage!,
                      onRetry: () => context
                          .read<RoomCubit>()
                          .fetchRoomsByVenue(widget.venue.id),
                    );
                  }

                  if (state.rooms.isEmpty) {
                    return const AppEmptyView(
                      icon: Icons.meeting_room_outlined,
                      title: 'No rooms available',
                      subtitle: 'This venue has no rooms listed yet.',
                    );
                  }

                  return RefreshIndicator(
                    color: AppColors.primary,
                    onRefresh: () => context
                        .read<RoomCubit>()
                        .fetchRoomsByVenue(widget.venue.id),
                    child: RoomPlan(
                      rooms: state.rooms,
                      selectedRoomId: _selectedRoom?.id,
                      onRoomSelected: (room) {
                        setState(() => _selectedRoom = room);
                      },
                    ),
                  );
                },
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
              child: SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: _selectedRoom == null ? null : _continueToBooking,
                  child: const Text('Continue'),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
