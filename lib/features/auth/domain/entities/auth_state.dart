import 'package:flutter/foundation.dart';
import 'auth_session.dart';
import 'auth_user.dart';

/// Conceptual authentication statuses.
enum AuthStatus {
  initializing,
  unauthenticated,
  authenticated,
  authRequired,
  error,
}

/// Immutable state representing global application authentication status.
@immutable
class GlobalAuthState {
  const GlobalAuthState({
    required this.status,
    this.session,
    this.errorMessage,
  });

  final AuthStatus status;
  final AuthSession? session;
  final String? errorMessage;

  AuthUser? get user => session?.user;
  bool get isAuthenticated =>
      status == AuthStatus.authenticated && session != null;
  bool get isInitializing => status == AuthStatus.initializing;
  bool get isAuthRequired => status == AuthStatus.authRequired;
  bool get isUnauthenticated => status == AuthStatus.unauthenticated;

  const GlobalAuthState.initializing()
    : status = AuthStatus.initializing,
      session = null,
      errorMessage = null;

  const GlobalAuthState.unauthenticated()
    : status = AuthStatus.unauthenticated,
      session = null,
      errorMessage = null;

  const GlobalAuthState.authenticated(AuthSession authenticatedSession)
    : status = AuthStatus.authenticated,
      session = authenticatedSession,
      errorMessage = null;

  const GlobalAuthState.authRequired({String? message})
    : status = AuthStatus.authRequired,
      session = null,
      errorMessage = message ?? 'Authentication required. Please log in.';

  const GlobalAuthState.error(String message)
    : status = AuthStatus.error,
      session = null,
      errorMessage = message;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is GlobalAuthState &&
          runtimeType == other.runtimeType &&
          status == other.status &&
          session == other.session &&
          errorMessage == other.errorMessage;

  @override
  int get hashCode => Object.hash(status, session, errorMessage);

  @override
  String toString() =>
      'GlobalAuthState(status: $status, user: ${user?.email}, error: $errorMessage)';
}
