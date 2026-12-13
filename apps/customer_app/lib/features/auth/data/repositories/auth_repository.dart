import 'package:firebase_auth/firebase_auth.dart';

/// Handles Firebase Authentication operations for the customer app.
///
/// Only manages authentication (sign-in, registration, sign-out, and auth state
/// stream). Customer profile documents in Firestore are handled separately by
/// [CustomerRepository] from `coworking_core`.
class AuthRepository {
  final FirebaseAuth _auth;

  AuthRepository({FirebaseAuth? auth}) : _auth = auth ?? FirebaseAuth.instance;

  /// Emits the current [User] whenever sign-in state changes (including
  /// initial session restore on app launch and sign-out).
  Stream<User?> get authStateChanges => _auth.authStateChanges();

  /// Returns the currently signed-in [User], or `null` if signed out.
  User? get currentUser => _auth.currentUser;

  /// Signs in an existing user with email and password.
  Future<User?> signIn({
    required String email,
    required String password,
  }) async {
    final credential = await _auth.signInWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
    return credential.user;
  }

  /// Creates a new Firebase Auth account with email and password and signs
  /// the user in automatically.
  Future<User?> register({
    required String email,
    required String password,
  }) async {
    final credential = await _auth.createUserWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
    return credential.user;
  }

  /// Signs out the current user from Firebase Auth.
  Future<void> signOut() async {
    await _auth.signOut();
  }
}
