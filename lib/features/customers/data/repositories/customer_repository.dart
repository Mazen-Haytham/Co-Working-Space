import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/customer.dart';

/// Handles Firestore communication for the 'customers' collection.
///
/// Each customer document uses the signed-in user's Firebase Authentication UID
/// (`_auth.currentUser?.uid`) as its document ID so every user has exactly one
/// profile document at `customers/{uid}`.
class CustomerRepository {
  final CollectionReference<Map<String, dynamic>> _col;
  final FirebaseAuth _auth;

  /// Constructor with dependency injection for [FirebaseFirestore] and [FirebaseAuth].
  CustomerRepository({
    FirebaseFirestore? firestore,
    FirebaseAuth? auth,
  })  : _col = (firestore ?? FirebaseFirestore.instance).collection('customers'),
        _auth = auth ?? FirebaseAuth.instance;

  /// Fetches the profile of the currently signed-in customer.
  ///
  /// Returns `null` if no user is signed in (`currentUser == null`) or if
  /// the profile document does not exist yet in Firestore.
  Future<Customer?> fetchCustomerProfile() async {
    // FirebaseAuth.currentUser is null when nobody is signed in.
    final currentUser = _auth.currentUser;
    if (currentUser == null) return null;

    final doc = await _col.doc(currentUser.uid).get();
    if (!doc.exists) return null;
    return Customer.fromDoc(doc);
  }

  /// Creates the customer profile document using the Firebase Auth UID as the doc ID.
  ///
  /// Throws an [Exception] if no user is currently signed in.
  Future<void> createCustomerProfile(Customer customer) async {
    final currentUser = _auth.currentUser;
    if (currentUser == null) {
      throw Exception('User must be signed in to create a profile.');
    }

    // .doc(uid).set(...) writes to the exact document ID matching Auth UID.
    await _col.doc(currentUser.uid).set(customer.toMap());
  }

  /// Updates the currently signed-in customer's profile document in Firestore.
  ///
  /// Throws an [Exception] if no user is currently signed in.
  Future<void> updateCustomerProfile(Customer customer) async {
    final currentUser = _auth.currentUser;
    if (currentUser == null) {
      throw Exception('User must be signed in to update a profile.');
    }

    await _col.doc(currentUser.uid).update(customer.toMap());
  }
}
