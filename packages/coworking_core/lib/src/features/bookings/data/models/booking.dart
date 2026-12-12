import 'package:cloud_firestore/cloud_firestore.dart';

/// Represents a customer's booking for a room or workstation.
///
/// Firestore collection: 'bookings'
/// Fields:
///   customerId  : String    (Firebase Auth UID of the customer)
///   venueId     : String    (references 'venues')
///   roomId      : String    (references 'rooms')
///   bookingDate : Timestamp (date of the reservation)
///   timeSlotId  : String    (references 'timeSlots')
///   seatsBooked : int
///   status      : String    ('confirmed' / 'cancelled')
///   createdAt   : Timestamp (set by Firestore server on creation)
class Booking {
  final String id;
  final String customerId;
  final String venueId;
  final String roomId;
  final DateTime? bookingDate;
  final String timeSlotId;
  final int seatsBooked;
  final String status;
  final DateTime? createdAt;

  const Booking({
    required this.id,
    required this.customerId,
    required this.venueId,
    required this.roomId,
    required this.bookingDate,
    required this.timeSlotId,
    required this.seatsBooked,
    required this.status,
    this.createdAt,
  });

  /// Creates a [Booking] from a typed Firestore document snapshot.
  ///
  /// Firestore stores dates as [Timestamp] objects; we convert them safely
  /// to Dart [DateTime] values using `?.toDate()`.
  factory Booking.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? {};
    return Booking(
      id: doc.id,
      customerId: data['customerId'] as String? ?? '',
      venueId: data['venueId'] as String? ?? '',
      roomId: data['roomId'] as String? ?? '',
      bookingDate: (data['bookingDate'] as Timestamp?)?.toDate(),
      timeSlotId: data['timeSlotId'] as String? ?? '',
      seatsBooked: (data['seatsBooked'] as num?)?.toInt() ?? 0,
      status: data['status'] as String? ?? 'confirmed',
      createdAt: (data['createdAt'] as Timestamp?)?.toDate(),
    );
  }

  /// Converts this [Booking] into a Map for writing to Firestore.
  ///
  /// Note: When creating a new booking in [BookingRepository], `createdAt` is
  /// set using `FieldValue.serverTimestamp()` so the server's clock is used.
  Map<String, dynamic> toMap() => {
        'customerId': customerId,
        'venueId': venueId,
        'roomId': roomId,
        'bookingDate':
            bookingDate != null ? Timestamp.fromDate(bookingDate!) : null,
        'timeSlotId': timeSlotId,
        'seatsBooked': seatsBooked,
        'status': status,
        'createdAt': createdAt != null
            ? Timestamp.fromDate(createdAt!)
            : FieldValue.serverTimestamp(),
      };
}
