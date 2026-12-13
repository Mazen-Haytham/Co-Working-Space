import 'dart:async';
import 'dart:math' as math;

import 'package:coworking_core/coworking_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../app/route_args.dart';
import '../../../../core/services/fcm_sender_service.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../shared/widgets/state_views.dart';
import '../widgets/date_pill.dart';
import '../widgets/guest_stepper.dart';
import '../widgets/time_slot_picker.dart';

/// Booking form screen matching Figure 4: guest stepper, reservation date,
/// live time-slot chips, and booking submission.
class BookingScreen extends StatelessWidget {
  final BookingArgs args;

  const BookingScreen({super.key, required this.args});

  @override
  Widget build(BuildContext context) {
    return BlocProvider<RoomCubit>(
      create: (_) => RoomCubit(RoomRepository()),
      child: _BookingView(args: args),
    );
  }
}

class _BookingView extends StatefulWidget {
  final BookingArgs args;

  const _BookingView({required this.args});

  @override
  State<_BookingView> createState() => _BookingViewState();
}

class _BookingViewState extends State<_BookingView> {
  late int _guests;
  late DateTime _selectedDate;
  late final FcmSenderService _fcmSender;
  String? _selectedSlotId;
  String? _submittedSlotId;
  bool _awaitingBookingResult = false;

  int get _maxGuests => math.max(1, math.min(6, widget.args.room.seatsNumber));

  DateTime _dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

  @override
  void initState() {
    super.initState();
    _guests = 1;
    _selectedDate = _dateOnly(DateTime.now());
    _fcmSender = FcmSenderService();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final timeSlotCubit = context.read<TimeSlotCubit>();
      if (timeSlotCubit.state.timeSlots.isEmpty) {
        timeSlotCubit.fetchTimeSlots();
      }
      _watchAvailability();
    });
  }

  void _watchAvailability() {
    context.read<RoomCubit>().watchRoomAvailability(
      roomId: widget.args.room.id,
      date: _selectedDate,
    );
  }

  Future<void> _pickDate() async {
    final today = _dateOnly(DateTime.now());
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate.isBefore(today) ? today : _selectedDate,
      firstDate: today,
      lastDate: today.add(const Duration(days: 365)),
    );
    if (!mounted || picked == null) return;

    final normalized = _dateOnly(picked);
    if (normalized == _selectedDate) return;

    setState(() {
      _selectedDate = normalized;
      _selectedSlotId = null;
    });
    _watchAvailability();
  }

  void _submitBooking() {
    final slotId = _selectedSlotId;
    if (slotId == null || _awaitingBookingResult) return;

    _submittedSlotId = slotId;
    setState(() => _awaitingBookingResult = true);
    context.read<BookingCubit>().createBooking(
      venueId: widget.args.venue.id,
      roomId: widget.args.room.id,
      bookingDate: _selectedDate,
      timeSlotId: slotId,
      seatsBooked: _guests,
    );
  }

  void _notifyVendor() {
    final slotId = _submittedSlotId;
    _submittedSlotId = null;
    if (slotId == null) return;

    final timeSlots = context.read<TimeSlotCubit>().state.timeSlots;
    final matchedSlot = timeSlots.where((s) => s.id == slotId).firstOrNull;
    final slotLabel = matchedSlot?.label ?? slotId;

    unawaited(
      _fcmSender.notifyNewBooking(
        venueId: widget.args.venue.id,
        roomName: widget.args.room.name,
        venueName: widget.args.venue.name,
        dateLabel: DatePill.formatDisplayDate(_selectedDate),
        slotLabel: slotLabel,
        guests: _guests,
      ),
    );
  }

  Future<void> _showSuccessDialog() async {
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Booking confirmed'),
        content: Text(
          '${widget.args.room.name} at ${widget.args.venue.name} is booked '
          'for ${DatePill.formatDisplayDate(_selectedDate)}.',
        ),
        actions: [
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Done'),
          ),
        ],
      ),
    );
    if (!mounted) return;
    Navigator.popUntil(context, (route) => route.isFirst);
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final room = widget.args.room;

    return MultiBlocListener(
      listeners: [
        BlocListener<RoomCubit, RoomState>(
          listener: (context, roomState) {
            final takenIds = roomState.availabilities
                .where((a) => a.bookedSeats > 0)
                .map((a) => a.timeSlotId)
                .toSet();
            if (_selectedSlotId != null && takenIds.contains(_selectedSlotId)) {
              setState(() => _selectedSlotId = null);
            }
          },
        ),
        BlocListener<BookingCubit, BookingState>(
          listener: (context, bookingState) {
            if (!_awaitingBookingResult || bookingState.isLoading) return;
            setState(() => _awaitingBookingResult = false);

            if (bookingState.errorMessage != null) {
              _submittedSlotId = null;
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(bookingState.errorMessage!),
                  backgroundColor: AppColors.error,
                ),
              );
              _watchAvailability();
            } else {
              _notifyVendor();
              _showSuccessDialog();
            }
          },
        ),
      ],
      child: Scaffold(
        appBar: AppBar(title: Text(room.name)),
        body: SafeArea(
          child: Column(
            children: [
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Guests', style: textTheme.bodySmall),
                      const SizedBox(height: 10),
                      GuestStepper(
                        count: _guests,
                        min: 1,
                        max: _maxGuests,
                        onChanged: (value) => setState(() => _guests = value),
                      ),
                      const SizedBox(height: 28),
                      Text('Date', style: textTheme.bodySmall),
                      const SizedBox(height: 10),
                      DatePill(date: _selectedDate, onTap: _pickDate),
                      const SizedBox(height: 28),
                      Text('Time', style: textTheme.bodySmall),
                      const SizedBox(height: 12),
                      BlocBuilder<TimeSlotCubit, TimeSlotState>(
                        builder: (context, timeState) {
                          if (timeState.isLoading &&
                              timeState.timeSlots.isEmpty) {
                            return const Padding(
                              padding: EdgeInsets.symmetric(vertical: 24),
                              child: AppLoadingView(
                                message: 'Loading time slots...',
                              ),
                            );
                          }

                          if (timeState.errorMessage != null &&
                              timeState.timeSlots.isEmpty) {
                            return AppErrorView(
                              message: timeState.errorMessage!,
                              onRetry: () => context
                                  .read<TimeSlotCubit>()
                                  .fetchTimeSlots(),
                            );
                          }

                          if (timeState.timeSlots.isEmpty) {
                            return const AppEmptyView(
                              icon: Icons.schedule_rounded,
                              title: 'No time slots available',
                            );
                          }

                          return BlocBuilder<RoomCubit, RoomState>(
                            builder: (context, roomState) {
                              final takenIds = roomState.availabilities
                                  .where((a) => a.bookedSeats > 0)
                                  .map((a) => a.timeSlotId)
                                  .toSet();

                              return TimeSlotPicker(
                                timeSlots: timeState.timeSlots,
                                takenSlotIds: takenIds,
                                selectedSlotId: _selectedSlotId,
                                onSlotSelected: (slot) {
                                  setState(() => _selectedSlotId = slot.id);
                                },
                              );
                            },
                          );
                        },
                      ),
                    ],
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                child: BlocBuilder<BookingCubit, BookingState>(
                  buildWhen: (prev, curr) => prev.isLoading != curr.isLoading,
                  builder: (context, bookingState) {
                    final canSubmit =
                        _selectedSlotId != null &&
                        !bookingState.isLoading &&
                        room.seatsNumber >= 1;

                    return SizedBox(
                      width: double.infinity,
                      child: FilledButton(
                        onPressed: canSubmit ? _submitBooking : null,
                        child: bookingState.isLoading
                            ? const SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: AppColors.surface,
                                ),
                              )
                            : const Text('Book room'),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
