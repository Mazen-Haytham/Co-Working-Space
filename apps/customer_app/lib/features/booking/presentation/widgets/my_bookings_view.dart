import 'package:coworking_core/coworking_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../shared/widgets/state_views.dart';
import 'booking_card.dart';

/// Displays the signed-in customer's bookings in real time and supports
/// cancelling confirmed bookings.
class MyBookingsView extends StatefulWidget {
  const MyBookingsView({super.key});

  @override
  State<MyBookingsView> createState() => _MyBookingsViewState();
}

class _MyBookingsViewState extends State<MyBookingsView> {
  bool _awaitingCancelResult = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _loadData();
    });
  }

  void _loadData() {
    context.read<BookingCubit>().watchCustomerBookings();

    final venueCubit = context.read<VenueCubit>();
    if (venueCubit.state.venues.isEmpty && !venueCubit.state.isLoading) {
      venueCubit.fetchVenues();
    }

    final roomCubit = context.read<RoomCubit>();
    if (roomCubit.state.rooms.isEmpty && !roomCubit.state.isLoading) {
      roomCubit.fetchAllRooms();
    }

    final timeSlotCubit = context.read<TimeSlotCubit>();
    if (timeSlotCubit.state.timeSlots.isEmpty &&
        !timeSlotCubit.state.isLoading) {
      timeSlotCubit.fetchTimeSlots();
    }
  }

  Future<void> _confirmCancel(Booking booking, String venueName) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Cancel booking?'),
        content: Text(
          'Are you sure you want to cancel your booking at $venueName?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Keep'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            style: FilledButton.styleFrom(backgroundColor: AppColors.error),
            child: const Text('Cancel booking'),
          ),
        ],
      ),
    );

    if (!mounted || confirmed != true) return;
    setState(() => _awaitingCancelResult = true);
    context.read<BookingCubit>().cancelBooking(booking.id);
  }

  List<Booking> _sortedBookings(List<Booking> bookings) {
    final sorted = List<Booking>.from(bookings);
    sorted.sort((a, b) {
      final aDate = a.bookingDate ?? a.createdAt ?? DateTime(0);
      final bDate = b.bookingDate ?? b.createdAt ?? DateTime(0);
      final dateCmp = bDate.compareTo(aDate);
      if (dateCmp != 0) return dateCmp;
      final aCreated = a.createdAt ?? DateTime(0);
      final bCreated = b.createdAt ?? DateTime(0);
      return bCreated.compareTo(aCreated);
    });
    return sorted;
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<BookingCubit, BookingState>(
      listener: (context, bookingState) {
        if (!_awaitingCancelResult || bookingState.isLoading) return;
        setState(() => _awaitingCancelResult = false);

        if (bookingState.errorMessage != null) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(bookingState.errorMessage!),
              backgroundColor: AppColors.error,
            ),
          );
        } else {
          ScaffoldMessenger.of(context)
              .showSnackBar(const SnackBar(content: Text('Booking cancelled')));
        }
      },
      builder: (context, bookingState) {
        if (bookingState.isLoading && bookingState.bookings.isEmpty) {
          return const AppLoadingView(message: 'Loading your bookings...');
        }

        if (bookingState.errorMessage != null &&
            bookingState.bookings.isEmpty) {
          return AppErrorView(
            message: bookingState.errorMessage!,
            onRetry: _loadData,
          );
        }

        if (bookingState.bookings.isEmpty) {
          return const AppEmptyView(
            icon: Icons.event_note_outlined,
            title: 'No bookings yet',
            subtitle: 'Explore venues and book a room to see it here.',
          );
        }

        final venues = context.watch<VenueCubit>().state.venues;
        final rooms = context.watch<RoomCubit>().state.rooms;
        final timeSlots = context.watch<TimeSlotCubit>().state.timeSlots;

        final venueNames = {for (final v in venues) v.id: v.name};
        final roomNames = {for (final r in rooms) r.id: r.name};
        final slotLabels = {for (final t in timeSlots) t.id: t.label};

        final bookings = _sortedBookings(bookingState.bookings);

        return ListView.separated(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
          itemCount: bookings.length,
          separatorBuilder: (_, _) => const SizedBox(height: 12),
          itemBuilder: (context, index) {
            final booking = bookings[index];
            final venueName = venueNames[booking.venueId] ?? 'Workspace';
            final roomName = roomNames[booking.roomId] ?? 'Room';
            final slotLabel =
                slotLabels[booking.timeSlotId] ?? booking.timeSlotId;

            return BookingCard(
              booking: booking,
              venueName: venueName,
              roomName: roomName,
              timeSlotLabel: slotLabel,
              isBusy: bookingState.isLoading,
              onCancel: () => _confirmCancel(booking, venueName),
            );
          },
        );
      },
    );
  }
}
