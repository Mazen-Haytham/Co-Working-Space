import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/time_slot.dart';

/// Handles Firestore communication for the 'timeSlots' collection.
///
/// Responsibilities:
///   - Create, Read, Update, and Delete time slot documents in Firestore.
///   - Convert raw Firestore snapshots into typed [TimeSlot] instances.
class TimeSlotRepository {
  final CollectionReference<Map<String, dynamic>> _col;

  /// Constructor with dependency injection for [FirebaseFirestore].
  TimeSlotRepository({FirebaseFirestore? firestore})
    : _col = (firestore ?? FirebaseFirestore.instance).collection('timeSlots');

  // ---------------------------------------------------------------------------
  // CREATE
  // ---------------------------------------------------------------------------

  /// Creates a new time slot document in Firestore and returns the generated ID.
  Future<String> create(TimeSlot timeSlot) async {
    final docRef = await _col.add(timeSlot.toMap());
    return docRef.id;
  }

  /// Seeds the default five two-hour booking slots using stable document IDs.
  ///
  /// Calling this more than once updates the same documents instead of
  /// creating duplicates.
  Future<void> seedDefaultTimeSlots() async {
    const timeSlots = [
      TimeSlot(
        id: 'slot_09_00',
        startTime: '09:00',
        endTime: '11:00',
        label: '09:00',
      ),
      TimeSlot(
        id: 'slot_11_00',
        startTime: '11:00',
        endTime: '13:00',
        label: '11:00',
      ),
      TimeSlot(
        id: 'slot_13_00',
        startTime: '13:00',
        endTime: '15:00',
        label: '13:00',
      ),
      TimeSlot(
        id: 'slot_15_00',
        startTime: '15:00',
        endTime: '17:00',
        label: '15:00',
      ),
      TimeSlot(
        id: 'slot_17_00',
        startTime: '17:00',
        endTime: '19:00',
        label: '17:00',
      ),
    ];

    final batch = _col.firestore.batch();
    for (final timeSlot in timeSlots) {
      batch.set(_col.doc(timeSlot.id), timeSlot.toMap());
    }
    await batch.commit();
  }

  // ---------------------------------------------------------------------------
  // READ
  // ---------------------------------------------------------------------------

  /// Fetches all available time slots from Firestore.
  Future<List<TimeSlot>> fetchAll() async {
    final snap = await _col.get();
    return snap.docs.map(TimeSlot.fromDoc).toList();
  }

  /// Fetches a single time slot by its document ID.
  Future<TimeSlot?> fetchById(String id) async {
    final doc = await _col.doc(id).get();
    if (!doc.exists) return null;
    return TimeSlot.fromDoc(doc);
  }

  // ---------------------------------------------------------------------------
  // UPDATE
  // ---------------------------------------------------------------------------

  /// Updates an existing time slot document in Firestore using its document ID.
  Future<void> update(TimeSlot timeSlot) async {
    await _col.doc(timeSlot.id).update(timeSlot.toMap());
  }

  // ---------------------------------------------------------------------------
  // DELETE
  // ---------------------------------------------------------------------------

  /// Deletes a time slot document from Firestore by its document ID.
  Future<void> delete(String id) async {
    await _col.doc(id).delete();
  }
}
