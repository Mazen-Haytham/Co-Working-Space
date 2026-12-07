import 'package:cloud_firestore/cloud_firestore.dart';

/// Represents an available booking time slot (e.g. "09:00 AM - 11:00 AM").
///
/// Firestore collection: 'timeSlots'
/// Fields:
///   startTime : String
///   endTime   : String
///   label     : String
class TimeSlot {
  final String id;
  final String startTime;
  final String endTime;
  final String label;

  const TimeSlot({
    required this.id,
    required this.startTime,
    required this.endTime,
    required this.label,
  });

  /// Creates a [TimeSlot] from a typed Firestore document snapshot.
  factory TimeSlot.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? {};
    return TimeSlot(
      id: doc.id,
      startTime: data['startTime'] as String? ?? '',
      endTime: data['endTime'] as String? ?? '',
      label: data['label'] as String? ?? '',
    );
  }

  /// Converts this [TimeSlot] into a Map for writing to Firestore.
  Map<String, dynamic> toMap() => {
        'startTime': startTime,
        'endTime': endTime,
        'label': label,
      };
}
