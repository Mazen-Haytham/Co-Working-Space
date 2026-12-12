import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/room_availability.dart';

/// Handles Firestore communication for the 'roomAvailability' collection.
///
/// Responsibilities:
///   - Fetch availability for a specific room, date, and time slot.
///   - Atomically reserve and release seats inside a Firestore [Transaction].
class RoomAvailabilityRepository {
  final CollectionReference<Map<String, dynamic>> _col;

  /// Constructor with dependency injection for [FirebaseFirestore].
  RoomAvailabilityRepository({FirebaseFirestore? firestore})
    : _col = (firestore ?? FirebaseFirestore.instance).collection(
        'roomAvailability',
      );

  /// Fetches the availability document for a room, date, and time slot.
  /// Returns null if no bookings have been made for that combination yet.
  Future<RoomAvailability?> fetchAvailability({
    required String roomId,
    required DateTime date,
    required String timeSlotId,
  }) async {
    final id = RoomAvailability.buildId(roomId, date, timeSlotId);
    final doc = await _col.doc(id).get();
    if (!doc.exists) return null;
    return RoomAvailability.fromDoc(doc);
  }

  /// Fetches all availability documents for [roomId] on [date].
  Future<List<RoomAvailability>> fetchAvailabilityForRoomDate({
    required String roomId,
    required DateTime date,
  }) async {
    final snap = await _col
        .where('roomId', isEqualTo: roomId)
        .where('date', isEqualTo: RoomAvailability.formatDate(date))
        .get();
    return snap.docs.map(RoomAvailability.fromDoc).toList();
  }

  /// Streams real-time availability documents for [roomId] on [date].
  Stream<List<RoomAvailability>> watchAvailabilityForRoomDate({
    required String roomId,
    required DateTime date,
  }) {
    return _col
        .where('roomId', isEqualTo: roomId)
        .where('date', isEqualTo: RoomAvailability.formatDate(date))
        .snapshots()
        .map((snap) => snap.docs.map(RoomAvailability.fromDoc).toList());
  }

  /// Atomically locks the whole room + date + time slot inside [tx].
  ///
  /// Throws an [Exception] if [seatsToBook] exceeds [totalSeats], or if the
  /// availability document already exists with `bookedSeats > 0`.
  /// Otherwise creates or updates the document with `bookedSeats = seatsToBook`
  /// (the guest count for the booking).
  Future<void> reserveSeatsInTransaction(
    Transaction tx, {
    required String roomId,
    required DateTime date,
    required String timeSlotId,
    required int seatsToBook,
    required int totalSeats,
  }) async {
    if (seatsToBook > totalSeats) {
      throw Exception('Not enough seats available for this time slot.');
    }

    final availId = RoomAvailability.buildId(roomId, date, timeSlotId);
    final availRef = _col.doc(availId);

    final availSnap = await tx.get(availRef);
    final currentlyBooked = availSnap.exists
        ? (availSnap.data()?['bookedSeats'] as num?)?.toInt() ?? 0
        : 0;

    if (availSnap.exists && currentlyBooked > 0) {
      throw Exception('This time slot is already booked.');
    }

    if (availSnap.exists) {
      tx.update(availRef, {'bookedSeats': seatsToBook});
    } else {
      final availability = RoomAvailability(
        id: availId,
        roomId: roomId,
        date: RoomAvailability.formatDate(date),
        timeSlotId: timeSlotId,
        bookedSeats: seatsToBook,
        totalSeats: totalSeats,
      );
      tx.set(availRef, availability.toMap());
    }
  }

  /// Atomically frees the room + date + time slot inside [tx] when a booking
  /// is cancelled by resetting `bookedSeats` to `0`.
  Future<void> releaseSeatsInTransaction(
    Transaction tx, {
    required String roomId,
    required DateTime date,
    required String timeSlotId,
    required int seatsToRelease,
  }) async {
    final availId = RoomAvailability.buildId(roomId, date, timeSlotId);
    final availRef = _col.doc(availId);

    final availSnap = await tx.get(availRef);
    if (!availSnap.exists) return;

    tx.update(availRef, {'bookedSeats': 0});
  }
}
