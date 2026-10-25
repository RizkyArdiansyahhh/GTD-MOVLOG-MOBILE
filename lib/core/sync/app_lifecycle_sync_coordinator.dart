import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../features/auth/presentation/providers/auth_providers.dart';
import '../network/connectivity/connectivity_providers.dart';
import '../network/connectivity/connectivity_status.dart';
import 'sync_providers.dart';

/// Coordinator observing Flutter application lifecycle transitions and triggering
/// [SyncEngine.resume] strictly when the app returns to the foreground ([AppLifecycleState.resumed])
/// while the user is authenticated and the device has network connectivity.
class AppLifecycleSyncCoordinator {
  AppLifecycleSyncCoordinator({required Ref ref, WidgetsBinding? binding})
    : _ref = ref {
    try {
      final effectiveBinding = binding ?? WidgetsBinding.instance;
      _listener = AppLifecycleListener(
        binding: effectiveBinding,
        onStateChange: handleLifecycleStateChange,
      );
    } catch (_) {
      // Graceful fallback for test environments without WidgetsBinding
      _listener = null;
    }
  }

  final Ref _ref;
  AppLifecycleListener? _listener;
  bool _isDisposed = false;

  bool get isDisposed => _isDisposed;

  /// Handles incoming [AppLifecycleState] changes.
  ///
  /// On [AppLifecycleState.resumed]:
  /// - Verifies that [globalAuthProvider] is authenticated.
  /// - Verifies that [connectivityStatusProvider] is online.
  /// - Calls [SyncEngine.resume] if all guards pass.
  ///
  /// On [AppLifecycleState.paused], [AppLifecycleState.inactive],
  /// [AppLifecycleState.hidden], or [AppLifecycleState.detached]:
  /// - Strictly NO-OP. Does not mutate outbox records, alter retry counts,
  ///   modify idempotency keys, clear auth, or invoke OutboxProcessor directly.
  void handleLifecycleStateChange(AppLifecycleState state) {
    if (_isDisposed) return;

    switch (state) {
      case AppLifecycleState.resumed:
        _onResumed();
        break;
      case AppLifecycleState.inactive:
      case AppLifecycleState.paused:
      case AppLifecycleState.hidden:
      case AppLifecycleState.detached:
        // Invariant: Non-resumed states must never trigger sync or mutate state
        break;
    }
  }

  void _onResumed() {
    final authState = _ref.read(globalAuthProvider);
    if (!authState.isAuthenticated) {
      return;
    }

    final connectivity = _ref.read(connectivityStatusProvider);
    if (connectivity != ConnectivityStatus.online) {
      return;
    }

    try {
      final syncEngine = _ref.read(syncEngineProvider);
      syncEngine.resume();
    } catch (_) {
      // Gracefully ignore in environments where syncEngine is unprovided
    }
  }

  /// Disposes the coordinator and unregisters the [AppLifecycleListener].
  void dispose() {
    _isDisposed = true;
    _listener?.dispose();
    _listener = null;
  }
}

/// Provider for [AppLifecycleSyncCoordinator].
/// Automatically disposed when the enclosing ProviderContainer/Scope is destroyed.
final appLifecycleSyncCoordinatorProvider =
    Provider<AppLifecycleSyncCoordinator>((ref) {
      final coordinator = AppLifecycleSyncCoordinator(ref: ref);
      ref.onDispose(() {
        coordinator.dispose();
      });
      return coordinator;
    });
