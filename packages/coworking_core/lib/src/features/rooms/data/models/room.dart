import 'package:cloud_firestore/cloud_firestore.dart';

/// Represents a room or workstation within a venue.
///
/// Firestore collection: 'rooms'
/// Fields:
///   venueId     : String (references a document in 'venues')
///   name        : String (e.g., "Conference Room A", "Hot Desk 12")
///   type        : String ("Workstation" / "Room")
///   seatsNumber : int
class Room {
  final String id;
  final String venueId;
  final String name;
  final String type;
  final int seatsNumber;

  const Room({
    required this.id,
    required this.venueId,
    required this.name,
    required this.type,
    required this.seatsNumber,
  });

  /// Creates a [Room] from a typed Firestore document snapshot.
  factory Room.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? {};
    return Room(
      id: doc.id,
      venueId: data['venueId'] as String? ?? '',
      name: data['name'] as String? ?? '',
      type: data['type'] as String? ?? 'Room',
      seatsNumber: (data['seatsNumber'] as num?)?.toInt() ?? 0,
    );
  }

  /// Converts this [Room] into a Map for writing to Firestore.
  Map<String, dynamic> toMap() => {
        'venueId': venueId,
        'name': name,
        'type': type,
        'seatsNumber': seatsNumber,
      };
}
