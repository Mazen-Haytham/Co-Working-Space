import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/category.dart';

/// Handles Firestore communication for the 'categories' collection.
///
/// Responsibilities:
///   - Create, Read, Update, and Delete documents in Firestore.
///   - Convert Firestore snapshots into typed [Category] objects.
class CategoryRepository {
  final CollectionReference<Map<String, dynamic>> _col;

  /// Constructor with dependency injection for [FirebaseFirestore].
  CategoryRepository({FirebaseFirestore? firestore})
      : _col = (firestore ?? FirebaseFirestore.instance)
            .collection('categories');

  // ---------------------------------------------------------------------------
  // CREATE
  // ---------------------------------------------------------------------------

  /// Creates a new category document in Firestore and returns the generated ID.
  Future<String> create(String name) async {
    final docRef = await _col.add({'name': name});
    return docRef.id;
  }

  // ---------------------------------------------------------------------------
  // READ
  // ---------------------------------------------------------------------------

  /// Fetches all categories from the 'categories' collection.
  Future<List<Category>> fetchAll() async {
    final snap = await _col.get();
    return snap.docs.map(Category.fromDoc).toList();
  }

  /// Fetches a single category by its document ID.
  Future<Category?> fetchById(String id) async {
    final doc = await _col.doc(id).get();
    if (!doc.exists) return null;
    return Category.fromDoc(doc);
  }

  /// Searches categories whose name contains [query] (case-insensitive).
  Future<List<Category>> searchByName(String query) async {
    final trimmed = query.trim().toLowerCase();
    final all = await fetchAll();
    if (trimmed.isEmpty) return all;
    return all
        .where((cat) => cat.name.toLowerCase().contains(trimmed))
        .toList();
  }

  // ---------------------------------------------------------------------------
  // UPDATE
  // ---------------------------------------------------------------------------

  /// Updates an existing category's name by its document ID.
  Future<void> update(String id, String name) async {
    await _col.doc(id).update({'name': name});
  }

  // ---------------------------------------------------------------------------
  // DELETE
  // ---------------------------------------------------------------------------

  /// Deletes a category document along with all related venues and their rooms.
  Future<void> delete(String id) async {
    final firestore = _col.firestore;
    final venuesSnap = await firestore
        .collection('venues')
        .where('categoryId', isEqualTo: id)
        .get();

    final refsToDelete = <DocumentReference<Map<String, dynamic>>>[];

    for (final venueDoc in venuesSnap.docs) {
      final roomsSnap = await firestore
          .collection('rooms')
          .where('venueId', isEqualTo: venueDoc.id)
          .get();
      for (final roomDoc in roomsSnap.docs) {
        refsToDelete.add(roomDoc.reference);
      }
      refsToDelete.add(venueDoc.reference);
    }

    refsToDelete.add(_col.doc(id));
    await _deleteRefsInBatches(firestore, refsToDelete);
  }

  Future<void> _deleteRefsInBatches(
    FirebaseFirestore firestore,
    List<DocumentReference<Map<String, dynamic>>> refs,
  ) async {
    const batchLimit = 500;
    for (var i = 0; i < refs.length; i += batchLimit) {
      final end = (i + batchLimit < refs.length) ? i + batchLimit : refs.length;
      final batch = firestore.batch();
      for (final ref in refs.sublist(i, end)) {
        batch.delete(ref);
      }
      await batch.commit();
    }
  }
}
