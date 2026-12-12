import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../../../rooms/data/repositories/room_availability_repository.dart';
import '../../../rooms/data/repositories/room_repository.dart';
import '../models/booking.dart';

/// Handles Firestore communication for the 'bookings' collection.
///
/// Responsibilities:
///   - Atomically create bookings using a Firestore transaction, delegating
///     room lookups to [RoomRepository] and seat-counter updates to
///     [RoomAvailabilityRepository].
///   - Atomically cancel bookings and restore available seats.
///   - Query bookings for the current customer or for a specific room.
///   - Stream real-time booking changes using `docChanges`.
class BookingRepository {
  final FirebaseFirestore _firestore;
  final FirebaseAuth _auth;
  final RoomRepository _roomRepository;
  final RoomAvailabilityRepository _roomAvailabilityRepository;

  late final CollectionReference<Map<String, dynamic>> _bookingsCol = _firestore
      .collection('bookings');

  /// Constructor with dependency injection for [FirebaseFirestore], [FirebaseAuth],
  /// [RoomRepository], and [RoomAvailabilityRepository].
  BookingRepository({
    FirebaseFirestore? firestore,
    FirebaseAuth? auth,
    RoomRepository? roomRepository,
    RoomAvailabilityRepository? roomAvailabilityRepository,
  }) : _firestore = firestore ?? FirebaseFirestore.instance,
       _auth = auth ?? FirebaseAuth.instance,
       _roomRepository = roomRepository ?? RoomRepository(firestore: firestore),
       _roomAvailabilityRepository =
           roomAvailabilityRepository ??
           RoomAvailabilityRepository(firestore: firestore);

  // ---------------------------------------------------------------------------
  // CREATE BOOKING (ATOMIC TRANSACTION)
  // ---------------------------------------------------------------------------

  /// Creates a booking atomically inside a Firestore transaction.
  ///
  /// Uses [RoomRepository] to fetch the room's capacity and
  /// [RoomAvailabilityRepository] to atomically check & increment `bookedSeats`.
  /// Returns the generated booking document ID.
  Future<String> createBooking({
    required String venueId,
    required String roomId,
    required DateTime bookingDate,
    required String timeSlotId,
    required int seatsBooked,
  }) async {
    // Firebase Auth manages the signed-in user session.
    // currentUser is null if nobody is signed in, so we check before reading uid.
    final currentUser = _auth.currentUser;
    if (currentUser == null) {
      throw Exception('User must be signed in to create a booking.');
    }

    if (seatsBooked < 1 || seatsBooked > 6) {
      throw Exception('Seats booked must be between 1 and 6.');
    }

    final customerId = currentUser.uid;

    // Fetch the room through RoomRepository instead of accessing 'rooms' directly.
    final room = await _roomRepository.fetchById(roomId);
    if (room == null) {
      throw Exception('Room not found.');
    }

    final bookingRef = _bookingsCol.doc();

    await _firestore.runTransaction((tx) async {
      // 1. Check & reserve seats atomically via RoomAvailabilityRepository.
      await _roomAvailabilityRepository.reserveSeatsInTransaction(
        tx,
        roomId: roomId,
        date: bookingDate,
        timeSlotId: timeSlotId,
        seatsToBook: seatsBooked,
        totalSeats: room.seatsNumber,
      );

      // 2. Create the booking document with server-side timestamp.
      tx.set(bookingRef, {
        'customerId': customerId,
        'venueId': venueId,
        'roomId': roomId,
        'bookingDate': Timestamp.fromDate(bookingDate),
        'timeSlotId': timeSlotId,
        'seatsBooked': seatsBooked,
        'status': 'confirmed',
        'createdAt': FieldValue.serverTimestamp(),
      });
    });

    return bookingRef.id;
  }

  // ---------------------------------------------------------------------------
  // CANCEL BOOKING (ATOMIC TRANSACTION)
  // ---------------------------------------------------------------------------

  /// Cancels an existing booking and restores its seats via [RoomAvailabilityRepository].
  Future<void> cancelBooking(String bookingId) async {
    final currentUser = _auth.currentUser;
    if (currentUser == null) {
      throw Exception('User must be signed in to cancel a booking.');
    }

    final bookingRef = _bookingsCol.doc(bookingId);

    await _firestore.runTransaction((tx) async {
      final bookingSnap = await tx.get(bookingRef);
      if (!bookingSnap.exists) {
        throw Exception('Booking not found.');
      }

      final data = bookingSnap.data()!;
      final status = data['status'] as String? ?? '';
      if (status == 'cancelled') {
        // Already cancelled — avoid subtracting seats twice.
        return;
      }

      final roomId = data['roomId'] as String? ?? '';
      final timeSlotId = data['timeSlotId'] as String? ?? '';
      final bookingTimestamp = data['bookingDate'] as Timestamp?;
      final seatsBooked = (data['seatsBooked'] as num?)?.toInt() ?? 0;

      if (bookingTimestamp != null && roomId.isNotEmpty) {
        await _roomAvailabilityRepository.releaseSeatsInTransaction(
          tx,
          roomId: roomId,
          date: bookingTimestamp.toDate(),
          timeSlotId: timeSlotId,
          seatsToRelease: seatsBooked,
        );
      }

      tx.update(bookingRef, {'status': 'cancelled'});
    });
  }

  // ---------------------------------------------------------------------------
  // READ & REAL-TIME STREAM
  // ---------------------------------------------------------------------------

  /// Fetches all bookings for the currently signed-in customer.
  Future<List<Booking>> fetchBookingsForCurrentCustomer() async {
    // Check currentUser for null before accessing uid.
    final currentUser = _auth.currentUser;
    if (currentUser == null) {
      throw Exception('User must be signed in to view bookings.');
    }

    final snap = await _bookingsCol
        .where('customerId', isEqualTo: currentUser.uid)
        .get();
    return snap.docs.map(Booking.fromDoc).toList();
  }

  /// Fetches all bookings for a specific room.
  Future<List<Booking>> fetchBookingsByRoom(String roomId) async {
    final snap = await _bookingsCol.where('roomId', isEqualTo: roomId).get();
    return snap.docs.map(Booking.fromDoc).toList();
  }

  /// Fetches all bookings for a specific venue.
  Future<List<Booking>> fetchBookingsByVenue(String venueId) async {
    final snap = await _bookingsCol.where('venueId', isEqualTo: venueId).get();
    return snap.docs.map(Booking.fromDoc).toList();
  }

  /// Returns a real-time stream of document changes for the current customer's
  /// bookings using Firestore `.snapshots()` and `snap.docChanges`.
  Stream<List<DocumentChange<Map<String, dynamic>>>>
  customerBookingsChangesStream() {
    final currentUser = _auth.currentUser;
    if (currentUser == null) {
      return Stream.error(
        Exception('User must be signed in to stream bookings.'),
      );
    }

    return _bookingsCol
        .where('customerId', isEqualTo: currentUser.uid)
        .snapshots()
        .map((snap) => snap.docChanges);
  }

  /// Returns a real-time stream of document changes for all bookings belonging
  /// to [venueId].
  Stream<List<DocumentChange<Map<String, dynamic>>>> venueBookingsChangesStream(
    String venueId,
  ) {
    return _bookingsCol
        .where('venueId', isEqualTo: venueId)
        .snapshots()
        .map((snap) => snap.docChanges);
  }
}
