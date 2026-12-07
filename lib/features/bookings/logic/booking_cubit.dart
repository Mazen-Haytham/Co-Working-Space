import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../data/models/booking.dart';
import '../data/repositories/booking_repository.dart';
import 'booking_state.dart';

/// Cubit responsible for managing booking operations and state.
///
/// Communicates with [BookingRepository] to create, cancel, fetch, and stream
/// bookings, emitting [BookingState] instances for the UI to consume.
class BookingCubit extends Cubit<BookingState> {
  final BookingRepository _bookingRepository;

  /// Active subscription for real-time customer booking document changes.
  StreamSubscription<List<DocumentChange<Map<String, dynamic>>>>?
      _bookingsSubscription;

  BookingCubit(this._bookingRepository) : super(const BookingState());

  // ---------------------------------------------------------------------------
  // CREATE & CANCEL OPERATIONS
  // ---------------------------------------------------------------------------

  /// Creates a booking atomically via [BookingRepository].
  ///
  /// If a real-time stream is not active, refreshes the current customer's
  /// bookings so the new booking (including server timestamp) appears in state.
  Future<void> createBooking({
    required String venueId,
    required String roomId,
    required DateTime bookingDate,
    required String timeSlotId,
    required int seatsBooked,
  }) async {
    emit(state.copyWith(isLoading: true, errorMessage: null));
    try {
      await _bookingRepository.createBooking(
        venueId: venueId,
        roomId: roomId,
        bookingDate: bookingDate,
        timeSlotId: timeSlotId,
        seatsBooked: seatsBooked,
      );

      if (_bookingsSubscription == null) {
        final bookings =
            await _bookingRepository.fetchBookingsForCurrentCustomer();
        emit(state.copyWith(isLoading: false, bookings: bookings));
      } else {
        // Real-time stream will receive DocumentChangeType.added automatically.
        emit(state.copyWith(isLoading: false));
      }
    } catch (e) {
      emit(state.copyWith(
        isLoading: false,
        errorMessage: e.toString().replaceFirst('Exception: ', ''),
      ));
    }
  }

  /// Cancels an existing booking and restores seat availability.
  Future<void> cancelBooking(String bookingId) async {
    emit(state.copyWith(isLoading: true, errorMessage: null));
    try {
      await _bookingRepository.cancelBooking(bookingId);

      if (_bookingsSubscription == null) {
        final updatedList = state.bookings.map((b) {
          if (b.id != bookingId) return b;
          return Booking(
            id: b.id,
            customerId: b.customerId,
            venueId: b.venueId,
            roomId: b.roomId,
            bookingDate: b.bookingDate,
            timeSlotId: b.timeSlotId,
            seatsBooked: b.seatsBooked,
            status: 'cancelled',
            createdAt: b.createdAt,
          );
        }).toList();

        emit(state.copyWith(isLoading: false, bookings: updatedList));
      } else {
        // Real-time stream will receive DocumentChangeType.modified automatically.
        emit(state.copyWith(isLoading: false));
      }
    } catch (e) {
      emit(state.copyWith(
        isLoading: false,
        errorMessage: e.toString().replaceFirst('Exception: ', ''),
      ));
    }
  }

  // ---------------------------------------------------------------------------
  // READ OPERATIONS
  // ---------------------------------------------------------------------------

  /// Fetches all bookings for the currently signed-in customer.
  Future<void> fetchBookingsForCurrentCustomer() async {
    emit(state.copyWith(isLoading: true, errorMessage: null));
    try {
      final bookings =
          await _bookingRepository.fetchBookingsForCurrentCustomer();
      emit(state.copyWith(isLoading: false, bookings: bookings));
    } catch (e) {
      emit(state.copyWith(
        isLoading: false,
        errorMessage: e.toString().replaceFirst('Exception: ', ''),
      ));
    }
  }

  /// Fetches all bookings for a specific room.
  Future<void> fetchBookingsByRoom(String roomId) async {
    emit(state.copyWith(isLoading: true, errorMessage: null));
    try {
      final bookings = await _bookingRepository.fetchBookingsByRoom(roomId);
      emit(state.copyWith(isLoading: false, bookings: bookings));
    } catch (e) {
      emit(state.copyWith(
        isLoading: false,
        errorMessage: 'Failed to load room bookings.',
      ));
    }
  }

  /// Fetches all bookings for a specific venue.
  Future<void> fetchBookingsByVenue(String venueId) async {
    emit(state.copyWith(isLoading: true, errorMessage: null));
    try {
      final bookings = await _bookingRepository.fetchBookingsByVenue(venueId);
      emit(state.copyWith(isLoading: false, bookings: bookings));
    } catch (e) {
      emit(state.copyWith(
        isLoading: false,
        errorMessage: 'Failed to load venue bookings.',
      ));
    }
  }

  // ---------------------------------------------------------------------------
  // REAL-TIME STREAM (docChanges)
  // ---------------------------------------------------------------------------

  /// Subscribes to real-time booking changes for the current customer using
  /// Firestore `docChanges`.
  void watchCustomerBookings() {
    _subscribeToBookingChanges(
      _bookingRepository.customerBookingsChangesStream(),
    );
  }

  /// Subscribes to real-time booking changes for [venueId] using Firestore
  /// `docChanges`.
  void watchVenueBookings(String venueId) {
    _subscribeToBookingChanges(
      _bookingRepository.venueBookingsChangesStream(venueId),
    );
  }

  void _subscribeToBookingChanges(
    Stream<List<DocumentChange<Map<String, dynamic>>>> stream,
  ) {
    emit(state.copyWith(isLoading: true, errorMessage: null));
    _bookingsSubscription?.cancel();

    bool isInitialSnapshot = true;

    _bookingsSubscription = stream.listen(
      (docChanges) {
        final List<Booking> updatedBookings = isInitialSnapshot
            ? []
            : List<Booking>.from(state.bookings);
        isInitialSnapshot = false;

        for (final change in docChanges) {
          final booking = Booking.fromDoc(change.doc);

          switch (change.type) {
            case DocumentChangeType.added:
              final index =
                  updatedBookings.indexWhere((b) => b.id == booking.id);
              if (index == -1) {
                updatedBookings.add(booking);
              } else {
                updatedBookings[index] = booking;
              }
              break;

            case DocumentChangeType.modified:
              final index =
                  updatedBookings.indexWhere((b) => b.id == booking.id);
              if (index != -1) {
                updatedBookings[index] = booking;
              } else {
                updatedBookings.add(booking);
              }
              break;

            case DocumentChangeType.removed:
              updatedBookings.removeWhere((b) => b.id == booking.id);
              break;
          }
        }

        emit(state.copyWith(isLoading: false, bookings: updatedBookings));
      },
      onError: (error) {
        emit(state.copyWith(
          isLoading: false,
          errorMessage: error.toString().replaceFirst('Exception: ', ''),
        ));
      },
    );
  }

  @override
  Future<void> close() {
    // Cancel the stream subscription when Cubit is disposed to prevent memory leaks.
    _bookingsSubscription?.cancel();
    return super.close();
  }
}
