import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/venue.dart';

/// Handles all Firestore communication for the 'venues' collection.
///
/// Responsibilities:
///   - Fetch documents from Firestore.
///   - Convert raw Firestore snapshots into typed Venue objects.
///   - Provide a real-time stream so the UI can update automatically.
///
/// This class does NOT manage state or trigger UI changes.
/// That is the Cubit's job. The Cubit calls this repository and
/// then emits the appropriate state.
class VenueRepository {
  /// The typed Firestore collection reference.
  ///
  /// We use CollectionReference<Map<String, dynamic>> so that every document
  /// snapshot coming from this reference is already typed — no manual casting
  /// needed in fromDoc().
  final CollectionReference<Map<String, dynamic>> _col;

  /// Constructor — FirebaseFirestore is injected so this class is testable.
  ///
  /// If no Firestore instance is provided, we use the default singleton.
  /// In production code you simply write: VenueRepository()
  /// In tests you can pass a mock: VenueRepository(firestore: mockFirestore)
  VenueRepository({FirebaseFirestore? firestore})
      : _col = (firestore ?? FirebaseFirestore.instance).collection('venues');

  // ---------------------------------------------------------------------------
  // One-time reads (Future)
  // Use these when you need data once — for example, loading a detail screen.
  // ---------------------------------------------------------------------------

  /// Fetches all venues from Firestore as a one-time read.
  Future<List<Venue>> fetchAll() async {
    final snap = await _col.get();
    return snap.docs.map(Venue.fromDoc).toList();
  }

  /// Fetches a single venue by its Firestore document ID.
  /// Returns null if the document does not exist.
  Future<Venue?> fetchById(String id) async {
    final doc = await _col.doc(id).get();
    if (!doc.exists) return null;
    return Venue.fromDoc(doc);
  }

  /// Fetches all venues belonging to a specific category.
  Future<List<Venue>> fetchByCategory(String categoryId) async {
    final snap = await _col
        .where('categoryId', isEqualTo: categoryId)
        .get();
    return snap.docs.map(Venue.fromDoc).toList();
  }

  // ---------------------------------------------------------------------------
  // Real-time stream (Stream)
  // Use this when you want the UI to update automatically whenever
  // the Firestore data changes — without the user refreshing manually.
  // ---------------------------------------------------------------------------

  /// Returns a stream that emits a new list of venues whenever
  /// any venue document is added, modified, or deleted in Firestore.
  ///
  /// .snapshots() opens a persistent connection to Firestore.
  /// .map() converts each raw snapshot into our typed List<Venue>.
  ///
  /// Important: the Cubit that listens to this stream must cancel the
  /// subscription in its close() method to prevent memory leaks.
  Stream<List<Venue>> venuesStream() {
    return _col.snapshots().map(
          (snap) => snap.docs.map(Venue.fromDoc).toList(),
        );
  }
}
