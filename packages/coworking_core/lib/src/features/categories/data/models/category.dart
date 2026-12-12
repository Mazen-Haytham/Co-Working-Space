import 'package:cloud_firestore/cloud_firestore.dart';

/// Represents a venue category (e.g., "Coworking Space", "Private Office", "Meeting Room").
///
/// Firestore collection: 'categories'
/// Fields:
///   name : String
class Category {
  final String id;
  final String name;

  const Category({
    required this.id,
    required this.name,
  });

  /// Creates a Category from a typed Firestore document snapshot.
  factory Category.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? {};
    return Category(
      id: doc.id,
      name: data['name'] as String? ?? '',
    );
  }

  /// Converts this Category to a Map for writing to Firestore.
  Map<String, dynamic> toMap() => {
        'name': name,
      };
}
