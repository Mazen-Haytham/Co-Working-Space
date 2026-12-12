import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../shared/widgets/empty_state.dart';
import '../../../../shared/widgets/error_state.dart';
import '../../../rooms/logic/room_cubit.dart';
import '../../../rooms/logic/room_state.dart';
import '../../../time_slots/data/models/time_slot.dart';
import '../../../time_slots/logic/time_slot_cubit.dart';
import '../../../time_slots/logic/time_slot_state.dart';
import '../../../venues/data/models/venue.dart';
import '../../data/models/booking.dart';
import '../../logic/booking_cubit.dart';
import '../../logic/booking_state.dart';
import '../widgets/date_selector.dart';
import '../widgets/room_slot_row.dart';

/// Displays live bookings per room and time slot for a single [venue] on a
/// selected date.
class VenueBookingsScreen extends StatefulWidget {
  final Venue venue;

  const VenueBookingsScreen({
    super.key,
    required this.venue,
  });

  @override
  State<VenueBookingsScreen> createState() => _VenueBookingsScreenState();
}

class _VenueBookingsScreenState extends State<VenueBookingsScreen> {
  late DateTime _selectedDate;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _selectedDate = DateTime(now.year, now.month, now.day);

    context.read<BookingCubit>().watchVenueBookings(widget.venue.id);
    context.read<RoomCubit>().fetchRoomsByVenue(widget.venue.id);

    final timeSlotCubit = context.read<TimeSlotCubit>();
    if (timeSlotCubit.state.timeSlots.isEmpty && !timeSlotCubit.state.isLoading) {
      timeSlotCubit.ensureDefaultTimeSlots();
    }
  }

  bool _isSameDay(DateTime? a, DateTime b) {
    if (a == null) return false;
    return a.year == b.year && a.month == b.month && a.day == b.day;
  }

  Map<String, Map<String, int>> _groupBookedSeats(List<Booking> bookings) {
    final result = <String, Map<String, int>>{};
    for (final booking in bookings) {
      if (booking.venueId != widget.venue.id) continue;
      if (booking.status == 'cancelled') continue;
      if (!_isSameDay(booking.bookingDate, _selectedDate)) continue;

      final roomMap = result.putIfAbsent(booking.roomId, () => {});
      roomMap[booking.timeSlotId] =
          (roomMap[booking.timeSlotId] ?? 0) + booking.seatsBooked;
    }
    return result;
  }

  void _retry() {
    context.read<BookingCubit>().watchVenueBookings(widget.venue.id);
    context.read<RoomCubit>().fetchRoomsByVenue(widget.venue.id);
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(
        title: Text('${widget.venue.name} Bookings'),
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: 8),
          DateSelector(
            selectedDate: _selectedDate,
            onDateSelected: (date) {
              setState(() {
                _selectedDate = date;
              });
            },
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
            child: Row(
              children: [
                _LegendItem(
                  color: AppColors.white,
                  borderColor: AppColors.stone,
                  label: 'Free',
                  textStyle: textTheme.bodyMedium,
                ),
                const SizedBox(width: 16),
                _LegendItem(
                  color: AppColors.marigold,
                  borderColor: AppColors.marigold,
                  label: 'Booked (seats)',
                  textStyle: textTheme.bodyMedium,
                ),
              ],
            ),
          ),
          Expanded(
            child: BlocBuilder<RoomCubit, RoomState>(
              builder: (context, roomState) {
                return BlocBuilder<BookingCubit, BookingState>(
                  builder: (context, bookingState) {
                    return BlocBuilder<TimeSlotCubit, TimeSlotState>(
                      builder: (context, slotState) {
                        final isLoading =
                            (roomState.isLoading && roomState.rooms.isEmpty) ||
                                (bookingState.isLoading &&
                                    bookingState.bookings.isEmpty);

                        if (isLoading) {
                          return const Center(
                            child: CircularProgressIndicator(
                              color: AppColors.spruce,
                            ),
                          );
                        }

                        final error =
                            roomState.errorMessage ?? bookingState.errorMessage;
                        if (error != null && roomState.rooms.isEmpty) {
                          return ErrorState(
                            message: error,
                            onRetry: _retry,
                          );
                        }

                        final rooms = roomState.rooms
                            .where((r) => r.venueId == widget.venue.id)
                            .toList();

                        if (rooms.isEmpty) {
                          return const EmptyState(
                            title: 'No rooms in this venue',
                            message:
                                'Add rooms to this venue before tracking slot bookings.',
                          );
                        }

                        final sortedSlots = List<TimeSlot>.from(
                          slotState.timeSlots,
                        )..sort((a, b) => a.startTime.compareTo(b.startTime));

                        final bookedByRoom = _groupBookedSeats(
                          bookingState.bookings,
                        );

                        return ListView.separated(
                          padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                          itemCount: rooms.length,
                          separatorBuilder: (_, __) =>
                              const SizedBox(height: 12),
                          itemBuilder: (context, index) {
                            final room = rooms[index];
                            return RoomSlotRow(
                              room: room,
                              timeSlots: sortedSlots,
                              bookedSeatsBySlotId:
                                  bookedByRoom[room.id] ?? const {},
                            );
                          },
                        );
                      },
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _LegendItem extends StatelessWidget {
  final Color color;
  final Color borderColor;
  final String label;
  final TextStyle? textStyle;

  const _LegendItem({
    required this.color,
    required this.borderColor,
    required this.label,
    required this.textStyle,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 16,
          height: 16,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(4),
            border: Border.all(color: borderColor),
          ),
        ),
        const SizedBox(width: 8),
        Text(label, style: textStyle),
      ],
    );
  }
}
