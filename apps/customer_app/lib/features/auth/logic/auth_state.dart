import 'package:equatable/equatable.dart';
import 'package:firebase_auth/firebase_auth.dart';

/// High-level authentication status for gating app navigation.
enum AuthStatus { unknown, authenticated, unauthenticated }

/// Immutable state for [AuthCubit].
///
/// Extends [Equatable] so `flutter_bloc` only rebuilds listeners/builders when
/// values actually change.
class AuthState extends Equatable {
  final AuthStatus status;
  final User? user;
  final bool isLoading;
  final String? errorMessage;

  const AuthState({
    this.status = AuthStatus.unknown,
    this.user,
    this.isLoading = false,
    this.errorMessage,
  });

  /// Returns a new [AuthState] preserving [status], [user], and [isLoading]
  /// unless overridden. Pass [clearUser] = `true` on sign-out.
  /// [errorMessage] resets to `null` unless explicitly provided.
  AuthState copyWith({
    AuthStatus? status,
    User? user,
    bool clearUser = false,
    bool? isLoading,
    String? errorMessage,
  }) {
    return AuthState(
      status: status ?? this.status,
      user: clearUser ? null : (user ?? this.user),
      isLoading: isLoading ?? this.isLoading,
      errorMessage: errorMessage,
    );
  }

  @override
  List<Object?> get props => [status, user?.uid, isLoading, errorMessage];
}
