import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/network/api_exception.dart';
import '../../../../core/sync/sync_providers.dart';
import '../../../../core/sync/sync_types.dart';
import '../../data/datasources/secure_token_storage.dart';
import '../../data/repositories/offline_auth_repository.dart';
import '../../domain/entities/auth_session.dart';
import '../../domain/entities/auth_state.dart';
import '../../domain/entities/auth_user.dart';
import '../../domain/repositories/auth_repository.dart';

/// Provider for [SecureTokenStorage].
final secureTokenStorageProvider = Provider<SecureTokenStorage>((ref) {
  return FlutterSecureTokenStorage();
});

/// Provider for [AuthRepository] backed by Laravel Sanctum API and secure storage.
final authRepositoryProvider = Provider<AuthRepository>((ref) {
  final apiClient = ref.watch(apiClientProvider);
  final storage = ref.watch(secureTokenStorageProvider);
  return OfflineAuthRepository(apiClient: apiClient, storage: storage);
});

/// StateNotifier managing global app-level authentication state.
class GlobalAuthNotifier extends StateNotifier<GlobalAuthState> {
  GlobalAuthNotifier(this._repository, {this.onAuthenticated})
    : super(const GlobalAuthState.initializing()) {
    restoreSession();
  }

  final AuthRepository _repository;
  final void Function()? onAuthenticated;

  /// Restores session on app startup.
  Future<void> restoreSession() async {
    state = const GlobalAuthState.initializing();
    try {
      final session = await _repository.restoreSession();
      if (!mounted) return;
      if (session != null) {
        state = GlobalAuthState.authenticated(session);
        onAuthenticated?.call();
      } else {
        state = const GlobalAuthState.unauthenticated();
      }
    } catch (_) {
      // Restore failure explicitly handled: transition to unauthenticated, do NOT hang or crash
      if (mounted) {
        state = const GlobalAuthState.unauthenticated();
      }
    }
  }

  /// Performs login, persists session, and transitions to authenticated.
  Future<AuthSession> login(
    String email,
    String password, {
    String? deviceName,
  }) async {
    final session = await _repository.login(
      email,
      password,
      deviceName: deviceName,
    );
    state = GlobalAuthState.authenticated(session);
    onAuthenticated?.call();
    return session;
  }

  /// Performs logout, revokes remote token (best-effort), wipes local credentials, transitions to unauthenticated.
  /// Network or server errors from the repository are intentionally swallowed —
  /// the local session is always cleared regardless of remote response.
  Future<void> logout() async {
    try {
      await _repository.logout();
    } catch (_) {
      // Best effort: swallow remote logout errors. Local state is always cleared.
    } finally {
      state = const GlobalAuthState.unauthenticated();
    }
  }

  /// Marks authentication as required (e.g. on 401 unauthenticated response).
  void markAuthRequired({String? message}) {
    state = GlobalAuthState.authRequired(message: message);
  }

  /// Manually updates authenticated session.
  void updateSession(AuthSession session) {
    state = GlobalAuthState.authenticated(session);
    onAuthenticated?.call();
  }
}

/// Global provider for [GlobalAuthState].
final globalAuthProvider =
    StateNotifierProvider<GlobalAuthNotifier, GlobalAuthState>((ref) {
      final repo = ref.watch(authRepositoryProvider);

      final notifier = GlobalAuthNotifier(
        repo,
        onAuthenticated: () {
          try {
            final syncEngine = ref.read(syncEngineProvider);
            syncEngine.resume();
          } catch (_) {
            // Gracefully ignore in environments where syncEngine is mocked or unprovided
          }
        },
      );

      // Listen to sync engine state for 401 session expiry / authRequired
      ref.listen<AsyncValue<SyncState>>(syncStateProvider, (previous, next) {
        final syncState = next.value;
        if (syncState != null && syncState.status == SyncStatus.authRequired) {
          notifier.markAuthRequired(
            message:
                syncState.lastError ?? 'Session expired. Please log in again.',
          );
        }
      });

      return notifier;
    });

/// Convenience provider for current authenticated [AuthUser].
final currentUserProvider = Provider<AuthUser?>((ref) {
  return ref.watch(globalAuthProvider).user;
});

/// Convenience provider for boolean authentication status.
final isAuthenticatedProvider = Provider<bool>((ref) {
  return ref.watch(globalAuthProvider).isAuthenticated;
});

/// StateNotifier for Login Screen UI state.
class LoginNotifier extends StateNotifier<AsyncValue<bool?>> {
  LoginNotifier(this._ref) : super(const AsyncData(null));

  final Ref _ref;

  /// Resets state back to idle / AsyncData(null)
  void reset() {
    state = const AsyncData(null);
  }

  /// Triggers login presentation flow
  Future<void> login(String username, String password) async {
    state = const AsyncLoading();
    try {
      await _ref.read(globalAuthProvider.notifier).login(username, password);
      state = const AsyncData(true);
    } on ApiException catch (e) {
      state = AsyncError(e.message, StackTrace.current);
    } catch (e, st) {
      final msg = e.toString().replaceFirst('Exception: ', '');
      state = AsyncError(msg, st);
    }
  }
}

/// Provider for [LoginNotifier]
final loginNotifierProvider =
    StateNotifierProvider<LoginNotifier, AsyncValue<bool?>>((ref) {
      return LoginNotifier(ref);
    });
