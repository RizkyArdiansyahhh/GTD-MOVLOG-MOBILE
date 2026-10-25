import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../features/auth/presentation/providers/auth_providers.dart';
import '../../sync/sync_providers.dart';
import 'connectivity_source.dart';
import 'connectivity_status.dart';

/// Provider for [ConnectivitySource].
/// In production, uses [NetworkConnectivitySource]. Overridable in tests with [InMemoryConnectivitySource].
final connectivitySourceProvider = Provider<ConnectivitySource>((ref) {
  return NetworkConnectivitySource();
});

/// StateNotifier managing current [ConnectivityStatus].
class ConnectivityNotifier extends StateNotifier<ConnectivityStatus> {
  ConnectivityNotifier(this._source) : super(ConnectivityStatus.unknown) {
    _init();
  }

  final ConnectivitySource _source;
  StreamSubscription<ConnectivityStatus>? _subscription;

  Future<void> _init() async {
    try {
      final initialStatus = await _source.checkStatus();
      if (mounted && state == ConnectivityStatus.unknown) {
        state = initialStatus;
      }
    } catch (_) {
      if (mounted && state == ConnectivityStatus.unknown) {
        state = ConnectivityStatus.unknown;
      }
    }

    _subscription = _source.onStatusChanged.listen((status) {
      if (mounted && state != status) {
        state = status;
      }
    });
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }
}

/// Provider exposing current [ConnectivityStatus].
final connectivityStatusProvider =
    StateNotifierProvider<ConnectivityNotifier, ConnectivityStatus>((ref) {
      final source = ref.watch(connectivitySourceProvider);
      return ConnectivityNotifier(source);
    });

/// Coordinator provider observing network connectivity and triggering [SyncEngine.resume]
/// strictly when transitioning from [ConnectivityStatus.offline] to [ConnectivityStatus.online]
/// while the user is authenticated.
final connectivitySyncCoordinatorProvider = Provider<void>((ref) {
  ref.listen<ConnectivityStatus>(connectivityStatusProvider, (previous, next) {
    // Only trigger sync when transitioning to online from an offline state
    if (previous == ConnectivityStatus.offline &&
        next == ConnectivityStatus.online) {
      final authState = ref.read(globalAuthProvider);
      if (authState.isAuthenticated) {
        try {
          final syncEngine = ref.read(syncEngineProvider);
          syncEngine.resume();
        } catch (_) {
          // Graceful fallback in environments where syncEngine is unprovided
        }
      }
    }
  });
});
