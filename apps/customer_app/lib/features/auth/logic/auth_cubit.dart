import 'dart:async';

import 'package:coworking_core/coworking_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../data/repositories/auth_repository.dart';
import 'auth_state.dart';

/// Coordinates authentication state and customer profile creation on register.
class AuthCubit extends Cubit<AuthState> {
  final AuthRepository _authRepository;
  final CustomerRepository _customerRepository;
  StreamSubscription<User?>? _authSubscription;

  AuthCubit(this._authRepository, this._customerRepository)
    : super(const AuthState()) {
    _authSubscription = _authRepository.authStateChanges.listen((user) {
      if (user != null) {
        emit(state.copyWith(status: AuthStatus.authenticated, user: user));
      } else {
        emit(
          state.copyWith(status: AuthStatus.unauthenticated, clearUser: true),
        );
      }
    });
  }

  /// Signs in an existing customer with email and password.
  Future<void> signIn({required String email, required String password}) async {
    if (state.isLoading) return;
    emit(state.copyWith(isLoading: true));
    try {
      await _authRepository.signIn(email: email, password: password);
      emit(state.copyWith(isLoading: false));
    } on FirebaseAuthException catch (e) {
      emit(
        state.copyWith(
          isLoading: false,
          errorMessage: _mapFirebaseAuthError(e.code),
        ),
      );
    } catch (_) {
      emit(
        state.copyWith(
          isLoading: false,
          errorMessage: 'Something went wrong. Please try again.',
        ),
      );
    }
  }

  /// Registers a new customer in Firebase Auth, then creates their profile
  /// document at `customers/{uid}` via [CustomerRepository].
  Future<void> register({
    required String firstName,
    required String lastName,
    required String email,
    required String phone,
    required String password,
  }) async {
    if (state.isLoading) return;
    emit(state.copyWith(isLoading: true));

    User? createdUser;
    try {
      createdUser = await _authRepository.register(
        email: email,
        password: password,
      );
    } on FirebaseAuthException catch (e) {
      emit(
        state.copyWith(
          isLoading: false,
          errorMessage: _mapFirebaseAuthError(e.code),
        ),
      );
      return;
    } catch (_) {
      emit(
        state.copyWith(
          isLoading: false,
          errorMessage: 'Something went wrong. Please try again.',
        ),
      );
      return;
    }

    if (createdUser == null) {
      emit(
        state.copyWith(
          isLoading: false,
          errorMessage: 'Account creation failed. Please try again.',
        ),
      );
      return;
    }

    // Auth succeeded and the user is now signed in; write their Firestore
    // profile at customers/{uid}. If this fails, keep them signed in and
    // surface a clear message rather than deleting the Auth account.
    try {
      final customer = Customer(
        id: createdUser.uid,
        firstName: firstName.trim(),
        lastName: lastName.trim(),
        email: email.trim(),
        phone: phone.trim(),
      );
      await _customerRepository.createCustomerProfile(customer);
      emit(
        state.copyWith(
          status: AuthStatus.authenticated,
          user: createdUser,
          isLoading: false,
        ),
      );
    } catch (_) {
      emit(
        state.copyWith(
          status: AuthStatus.authenticated,
          user: createdUser,
          isLoading: false,
          errorMessage: 'Account created, but your profile could not be saved. Please try again.',
        ),
      );
    }
  }

  /// Signs out the current customer.
  Future<void> signOut() async {
    if (state.isLoading) return;
    emit(state.copyWith(isLoading: true));
    try {
      await _authRepository.signOut();
      emit(state.copyWith(isLoading: false));
    } catch (_) {
      emit(
        state.copyWith(
          isLoading: false,
          errorMessage: 'Could not sign out. Please try again.',
        ),
      );
    }
  }

  /// Clears any displayed error message.
  void clearError() {
    emit(state.copyWith());
  }

  String _mapFirebaseAuthError(String code) {
    switch (code) {
      case 'invalid-email':
        return "That email address isn't valid.";
      case 'user-not-found':
      case 'wrong-password':
      case 'invalid-credential':
        return 'Incorrect email or password.';
      case 'user-disabled':
        return 'This account has been disabled.';
      case 'email-already-in-use':
        return 'An account already exists for this email.';
      case 'weak-password':
        return 'Password is too weak (use at least 6 characters).';
      case 'too-many-requests':
        return 'Too many attempts. Try again later.';
      case 'network-request-failed':
        return 'No internet connection.';
      case 'operation-not-allowed':
        return 'Email/password sign-in is not enabled.';
      default:
        return 'Something went wrong. Please try again.';
    }
  }

  @override
  Future<void> close() async {
    await _authSubscription?.cancel();
    return super.close();
  }
}
