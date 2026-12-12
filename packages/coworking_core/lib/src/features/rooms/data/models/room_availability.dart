import 'package:cloud_firestore/cloud_firestore.dart';

/// Tracks the number of booked seats for a specific room, date, and time slot.
///
/// Firestore collection: 'roomAvailability'
/// Document ID format  : `{roomId}_{YYYY-MM-DD}_{timeSlotId}`
/// Fields:
///   roomId      : String
///   date        : String (YYYY-MM-DD)
///   timeSlotId  : String
///   bookedSeats : int
///   totalSeats  : int
class RoomAvailability {
  final String id;
  final String roomId;
  final String date;
  final String timeSlotId;
  final int bookedSeats;
  final int totalSeats;

  const RoomAvailability({
    required this.id,
    required this.roomId,
    required this.date,
    required this.timeSlotId,
    required this.bookedSeats,
    required this.totalSeats,
  });

  /// Formats a [DateTime] as `YYYY-MM-DD` for consistent document IDs.
  static String formatDate(DateTime date) {
    final month = date.month.toString().padLeft(2, '0');
    final day = date.day.toString().padLeft(2, '0');
    return '${date.year}-$month-$day';
  }

  /// Builds the deterministic document ID `{roomId}_{YYYY-MM-DD}_{timeSlotId}`.
  static String buildId(String roomId, DateTime date, String timeSlotId) {
    return '${roomId}_${formatDate(date)}_$timeSlotId';
  }

  /// Creates a [RoomAvailability] from a typed Firestore document snapshot.
  factory RoomAvailability.fromDoc(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final data = doc.data() ?? {};
    return RoomAvailability(
      id: doc.id,
      roomId: data['roomId'] as String? ?? '',
      date: data['date'] as String? ?? '',
      timeSlotId: data['timeSlotId'] as String? ?? '',
      bookedSeats: (data['bookedSeats'] as num?)?.toInt() ?? 0,
      totalSeats: (data['totalSeats'] as num?)?.toInt() ?? 0,
    );
  }

  /// Converts this [RoomAvailability] into a Map for writing to Firestore.
  Map<String, dynamic> toMap() => {
        'roomId': roomId,
        'date': date,
        'timeSlotId': timeSlotId,
        'bookedSeats': bookedSeats,
        'totalSeats': totalSeats,
      };
}
