import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/room.dart';

/// Handles Firestore communication for the 'rooms' collection.
///
/// Responsibilities:
///   - Query rooms belonging to a specific venue.
///   - Retrieve a single room by its document ID.
///   - Retrieve all rooms.
///   - Convert raw snapshots into typed [Room] instances.
class RoomRepository {
  final CollectionReference<Map<String, dynamic>> _col;

  /// Constructor with dependency injection for [FirebaseFirestore].
  RoomRepository({FirebaseFirestore? firestore})
      : _col = (firestore ?? FirebaseFirestore.instance).collection('rooms');

  /// Fetches all rooms belonging to a specific venue.
  Future<List<Room>> fetchRoomsByVenue(String venueId) async {
    final snap = await _col.where('venueId', isEqualTo: venueId).get();
    return snap.docs.map(Room.fromDoc).toList();
  }

  /// Fetches a single room by its document ID.
  Future<Room?> fetchById(String id) async {
    final doc = await _col.doc(id).get();
    if (!doc.exists) return null;
    return Room.fromDoc(doc);
  }

  /// Fetches all rooms in the system.
  Future<List<Room>> fetchAll() async {
    final snap = await _col.get();
    return snap.docs.map(Room.fromDoc).toList();
  }
}
