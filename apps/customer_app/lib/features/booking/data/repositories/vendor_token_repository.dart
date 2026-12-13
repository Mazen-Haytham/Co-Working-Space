import 'package:cloud_firestore/cloud_firestore.dart';

/// Reads and cleans up vendor FCM device tokens in Firestore.
///
/// Tokens are stored in `vendorTokens/{token}` by the vendor app.
class VendorTokenRepository {
  static const String _collectionName = 'vendorTokens';

  final FirebaseFirestore _firestore;

  VendorTokenRepository({FirebaseFirestore? firestore})
    : _firestore = firestore ?? FirebaseFirestore.instance;

  /// Returns all registered vendor FCM tokens, falling back to the document ID
  /// if the `token` field is absent.
  Future<List<String>> fetchTokens() async {
    final snapshot = await _firestore.collection(_collectionName).get();
    final tokens = <String>[];
    for (final doc in snapshot.docs) {
      final raw = doc.data()['token'];
      final token = raw is String && raw.isNotEmpty ? raw : doc.id;
      if (token.isNotEmpty) {
        tokens.add(token);
      }
    }
    return tokens;
  }

  /// Deletes a stale/unregistered vendor token document by its token ID.
  Future<void> deleteToken(String token) async {
    if (token.isEmpty) return;
    await _firestore.collection(_collectionName).doc(token).delete();
  }
}
