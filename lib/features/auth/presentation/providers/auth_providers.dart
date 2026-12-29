import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/error_constants.dart';
import '../../../../core/network/api_config.dart';
import '../../../../core/network/api_exception.dart';
import '../../../../core/sync/sync_providers.dart';
import '../../../../core/sync/sync_types.dart';
import '../../../notifications/presentation/providers/notification_providers.dart';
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
  return OfflineAuthRepository(
    apiClient: apiClient,
    storage: storage,
    resolvePushIdForLogout: () {
      try {
        return ref
            .read(pushNotificationServiceProvider)
            .consumePushIdForLogout();
      } catch (_) {
        return null;
      }
    },
  );
});

/// StateNotifier managing global app-level authentication state.
class GlobalAuthNotifier extends StateNotifier<GlobalAuthState> {
  GlobalAuthNotifier(this._repository, {this.onAuthenticated, this.onLoggedOut})
    : super(const GlobalAuthState.initializing()) {
    restoreSession();
  }

  final AuthRepository _repository;
  final void Function()? onAuthenticated;
  final void Function()? onLoggedOut;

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
      onLoggedOut?.call();
    }
  }

  /// Marks authentication as required (e.g. on 401 unauthenticated response).
  void markAuthRequired({String? message}) {
    if (!mounted) return;
    state = GlobalAuthState.authRequired(message: message);
  }

  /// Manually updates authenticated session.
  void updateSession(AuthSession session) {
    state = GlobalAuthState.authenticated(session);
    onAuthenticated?.call();
  }
}

/// Global provider for [GlobalAuthState].
final globalAuthProvider = StateNotifierProvider<GlobalAuthNotifier, GlobalAuthState>((
  ref,
) {
  final repo = ref.watch(authRepositoryProvider);

  final notifier = GlobalAuthNotifier(
    repo,
    onAuthenticated: () {
      if (!kOnlineOnlyMode) {
        try {
          final syncEngine = ref.read(syncEngineProvider);
          syncEngine.resume();
        } catch (_) {
          // Gracefully ignore in environments where syncEngine is mocked or unprovided
        }
      }
      try {
        ref.read(pushNotificationServiceProvider).onAuthenticated();
      } catch (_) {
        // Best effort in environments where push service is unprovided
      }
      try {
        ref.read(unreadNotificationCountProvider.notifier).refresh();
      } catch (_) {
        // Best effort unread badge sync
      }
    },
    onLoggedOut: () {
      try {
        ref.read(unreadNotificationCountProvider.notifier).reset();
        ref.read(notificationInboxProvider.notifier).reset();
      } catch (_) {
        // Best effort cleanup on logout
      }
    },
  );

  // Listen to sync engine state for 401 session expiry / authRequired in offline-sync mode
  if (!kOnlineOnlyMode) {
    ref.listen<AsyncValue<SyncState>>(syncStateProvider, (previous, next) {
      final syncState = next.value;
      if (syncState != null && syncState.status == SyncStatus.authRequired) {
        notifier.markAuthRequired(
          message:
              syncState.lastError ?? 'Session expired. Please log in again.',
        );
      }
    });
  } else {
    ref.read(apiClientProvider).setOnUnauthorizedCallback((_) {
      Future.microtask(() {
        notifier.markAuthRequired(
          message: ErrorConstants.sessionExpiredMessage,
        );
      });
    });
  }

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

/// Discrete status values for [LoginUiState].
enum LoginStatus { initial, loading, success, error }

/// Immutable UI state for the Login Screen.
class LoginUiState {
  const LoginUiState({this.status = LoginStatus.initial, this.error});

  const LoginUiState.initial() : this(status: LoginStatus.initial);

  const LoginUiState.loading() : this(status: LoginStatus.loading);

  const LoginUiState.success() : this(status: LoginStatus.success);

  const LoginUiState.error(AppErrorDescriptor error)
    : this(status: LoginStatus.error, error: error);

  final LoginStatus status;
  final AppErrorDescriptor? error;

  bool get isLoading => status == LoginStatus.loading;
  bool get isSuccess => status == LoginStatus.success;
  bool get hasError => status == LoginStatus.error && error != null;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is LoginUiState &&
          runtimeType == other.runtimeType &&
          status == other.status &&
          error == other.error;

  @override
  int get hashCode => Object.hash(status, error);
}

/// StateNotifier for Login Screen UI state.
class LoginNotifier extends StateNotifier<LoginUiState> {
  LoginNotifier(this._ref) : super(const LoginUiState.initial());

  final Ref _ref;

  /// Resets state back to idle.
  void reset() {
    state = const LoginUiState.initial();
  }

  /// Clears only active error state (e.g. when user starts editing inputs).
  void clearError() {
    if (state.hasError) {
      state = const LoginUiState.initial();
    }
  }

  /// Triggers login presentation flow with normalized error mapping.
  Future<void> login(String email, String password) async {
    state = const LoginUiState.loading();
    final baseUrl = ApiConfig.resolveBaseUrl();
    try {
      await _ref.read(globalAuthProvider.notifier).login(email, password);
      state = const LoginUiState.success();
    } on ApiException catch (e) {
      state = LoginUiState.error(
        ErrorConstants.fromApiException(e, baseUrl: baseUrl),
      );
    } catch (e) {
      state = LoginUiState.error(
        ErrorConstants.resolveError(e, baseUrl: baseUrl),
      );
    }
  }
}

/// Provider for [LoginNotifier]
final loginNotifierProvider =
    StateNotifierProvider<LoginNotifier, LoginUiState>((ref) {
      return LoginNotifier(ref);
    });
