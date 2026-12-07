import 'package:cloud_firestore/cloud_firestore.dart';

/// Represents a customer profile stored in Firestore.
///
/// Firestore collection: 'customers'
/// Document ID         : Firebase Authentication UID (`user.uid`)
/// Fields:
///   firstName : String
///   lastName  : String
///   email     : String
///   phone     : String
///
/// Note: Passwords and password hashes are NEVER stored in Firestore.
/// Firebase Authentication handles credentials and session tokens securely.
class Customer {
  final String id;
  final String firstName;
  final String lastName;
  final String email;
  final String phone;

  const Customer({
    required this.id,
    required this.firstName,
    required this.lastName,
    required this.email,
    required this.phone,
  });

  /// Creates a [Customer] from a typed Firestore document snapshot.
  factory Customer.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? {};
    return Customer(
      id: doc.id,
      firstName: data['firstName'] as String? ?? '',
      lastName: data['lastName'] as String? ?? '',
      email: data['email'] as String? ?? '',
      phone: data['phone'] as String? ?? '',
    );
  }

  /// Converts this [Customer] into a Map for writing to Firestore.
  ///
  /// The document ID (`id`) is the Firebase Auth UID and is used as the
  /// Firestore document key rather than stored as a field inside the map.
  Map<String, dynamic> toMap() => {
        'firstName': firstName,
        'lastName': lastName,
        'email': email,
        'phone': phone,
      };
}
