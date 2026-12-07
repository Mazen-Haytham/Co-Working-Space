import 'package:cloud_firestore/cloud_firestore.dart';

/// Represents one venue (coworking space) from the Firestore 'venues' collection.
///
/// Firestore document structure:
///   name        : String
///   description : String
///   imageUrl    : String
///   categoryId  : String  (references a document in the 'categories' collection)
///   location    : Map { latitude: double, longitude: double }
class Venue {
  final String id;
  final String name;
  final String description;
  final String imageUrl;
  final String categoryId;
  final double latitude;
  final double longitude;

  const Venue({
    required this.id,
    required this.name,
    required this.description,
    required this.imageUrl,
    required this.categoryId,
    required this.latitude,
    required this.longitude,
  });

  /// Creates a Venue from a Firestore document snapshot.
  ///
  /// We use DocumentSnapshot<Map<String, dynamic>> (a typed snapshot) so that
  /// doc.data() already returns Map<String, dynamic>? without a manual cast.
  ///
  /// The ?? operator provides safe defaults when a field is missing or null,
  /// preventing crashes from incomplete Firestore documents.
  factory Venue.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? {};

    // 'location' is a nested map inside the document
    final location = (data['location'] as Map<String, dynamic>?) ?? {};

    return Venue(
      id: doc.id,
      name: data['name'] as String? ?? '',
      description: data['description'] as String? ?? '',
      imageUrl: data['imageUrl'] as String? ?? '',
      categoryId: data['categoryId'] as String? ?? '',
      // Firestore stores numbers as 'num'; we convert to double explicitly
      latitude: (location['latitude'] as num?)?.toDouble() ?? 0.0,
      longitude: (location['longitude'] as num?)?.toDouble() ?? 0.0,
    );
  }

  /// Converts this Venue to a Map suitable for writing to Firestore.
  ///
  /// We do NOT include 'id' here because Firestore manages the document ID
  /// separately — it is never stored as a field inside the document.
  Map<String, dynamic> toMap() => {
        'name': name,
        'description': description,
        'imageUrl': imageUrl,
        'categoryId': categoryId,
        'location': {
          'latitude': latitude,
          'longitude': longitude,
        },
      };
}
