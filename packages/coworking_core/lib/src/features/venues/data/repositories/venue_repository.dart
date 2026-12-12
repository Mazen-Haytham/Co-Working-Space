import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:image_picker/image_picker.dart';

import '../../../../core/services/cloudinary_service.dart';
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
  final CloudinaryService _cloudinaryService;

  /// Constructor — FirebaseFirestore and CloudinaryService are injected so this
  /// class is testable.
  ///
  /// If no instances are provided, defaults are used.
  VenueRepository({
    FirebaseFirestore? firestore,
    CloudinaryService? cloudinaryService,
  }) : _col = (firestore ?? FirebaseFirestore.instance).collection('venues'),
       _cloudinaryService = cloudinaryService ?? CloudinaryService();

  // ---------------------------------------------------------------------------
  // CREATE
  // ---------------------------------------------------------------------------

  /// Uploads [image] to Cloudinary and saves the new venue document in Firestore
  /// inside a single Firestore transaction, returning the created [Venue].
  ///
  /// Note: Firestore transactions guarantee atomicity for Firestore writes,
  /// though an external Cloudinary HTTP upload cannot be rolled back by Firestore
  /// if the Firestore commit fails after upload succeeds.
  Future<Venue> create(Venue venue, {required XFile image}) async {
    final docRef = _col.doc();
    late Venue createdVenue;

    await _col.firestore.runTransaction((tx) async {
      final imageUrl = await _cloudinaryService.uploadVenueImage(image);

      createdVenue = Venue(
        id: docRef.id,
        name: venue.name,
        description: venue.description,
        imageUrl: imageUrl,
        categoryId: venue.categoryId,
        latitude: venue.latitude,
        longitude: venue.longitude,
      );

      tx.set(docRef, createdVenue.toMap());
    });

    return createdVenue;
  }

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
    final snap = await _col.where('categoryId', isEqualTo: categoryId).get();
    return snap.docs.map(Venue.fromDoc).toList();
  }

  /// Searches venues whose name contains [query] (case-insensitive).
  Future<List<Venue>> searchByName(String query) async {
    final trimmed = query.trim().toLowerCase();
    final all = await fetchAll();
    if (trimmed.isEmpty) return all;
    return all
        .where((venue) => venue.name.toLowerCase().contains(trimmed))
        .toList();
  }

  // ---------------------------------------------------------------------------
  // Real-time stream (Stream)
  // Use this when you want the UI to update automatically whenever
  // the Firestore data changes — without the user refreshing manually.
  // ---------------------------------------------------------------------------

  /// Returns a stream of document changes whenever any venue document
  /// is added, modified, or deleted in Firestore.
  ///
  /// Uses Firestore's [.snapshots()] and maps each snapshot to its [docChanges],
  /// allowing the listening Cubit to process only added, modified, or removed
  /// documents rather than rebuilding the full list from scratch on every change.
  Stream<List<DocumentChange<Map<String, dynamic>>>> venuesStream() {
    return _col.snapshots().map((snap) => snap.docChanges);
  }

  // ---------------------------------------------------------------------------
  // UPDATE
  // ---------------------------------------------------------------------------

  /// Updates an existing venue document in Firestore using its document ID.
  ///
  /// If [newImage] is provided, uploads it to Cloudinary first and saves the
  /// new secure URL on the venue document. Returns the updated [Venue].
  Future<Venue> update(Venue venue, {XFile? newImage}) async {
    final String imageUrl = newImage != null
        ? await _cloudinaryService.uploadVenueImage(newImage)
        : venue.imageUrl;

    final updatedVenue = Venue(
      id: venue.id,
      name: venue.name,
      description: venue.description,
      imageUrl: imageUrl,
      categoryId: venue.categoryId,
      latitude: venue.latitude,
      longitude: venue.longitude,
    );

    await _col.doc(updatedVenue.id).update(updatedVenue.toMap());
    return updatedVenue;
  }

  // ---------------------------------------------------------------------------
  // DELETE
  // ---------------------------------------------------------------------------

  /// Deletes a venue document from Firestore by its document ID.
  Future<void> delete(String id) async {
    await _col.doc(id).delete();
  }
}
