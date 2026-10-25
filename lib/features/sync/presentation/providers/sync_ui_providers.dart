import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/network/connectivity/connectivity_providers.dart';
import '../../../../core/network/connectivity/connectivity_status.dart';
import '../../../../core/sync/sync_providers.dart';
import '../../../../core/sync/sync_types.dart';
import '../../../auth/presentation/providers/auth_providers.dart';
import '../models/sync_ui_state.dart';

String _formatTime(DateTime dateTime) {
  final local = dateTime.toLocal();
  final hour = local.hour.toString().padLeft(2, '0');
  final minute = local.minute.toString().padLeft(2, '0');
  return '$hour:$minute';
}

/// Derived Riverpod provider determining user-facing sync status with strict priority.
///
/// Priority Order:
/// 1. AUTH REQUIRED (takes precedence over all)
/// 2. OFFLINE (network interface unavailable)
/// 3. SYNCING (sync cycle actively running)
/// 4. ERROR (sync failed with retryable error)
/// 5. ONLINE / IDLE (all synced, pending, or containing failed operations)
final syncUiStateProvider = Provider<SyncUiState>((ref) {
  final connectivity = ref.watch(connectivityStatusProvider);
  final authState = ref.watch(globalAuthProvider);
  final syncStateAsync = ref.watch(syncStateProvider);
  final pendingCountAsync = ref.watch(pendingOutboxCountProvider);
  final failedCountAsync = ref.watch(failedOutboxCountProvider);

  final syncState = syncStateAsync.valueOrNull ?? const SyncState();
  final pendingCount = pendingCountAsync.valueOrNull ?? 0;
  final failedCount = failedCountAsync.valueOrNull ?? 0;
  final lastSyncAt = syncState.lastSyncAt;

  final isOnline = connectivity == ConnectivityStatus.online;
  final isOffline = connectivity == ConnectivityStatus.offline;
  final isAuthenticated = authState.isAuthenticated;

  // 1. AUTH REQUIRED (Priority 1)
  if (authState.isAuthRequired || syncState.status == SyncStatus.authRequired) {
    final String subtitle;
    if (pendingCount > 0 && failedCount > 0) {
      subtitle = '$pendingCount changes preserved • $failedCount failed';
    } else if (pendingCount > 0) {
      subtitle = '$pendingCount changes preserved';
    } else if (failedCount > 0) {
      subtitle = 'Pending changes preserved • $failedCount failed';
    } else {
      subtitle = 'Pending changes are preserved';
    }

    return SyncUiState(
      badgeType: SyncUiBadgeType.authRequired,
      title: 'Sign in required',
      subtitle: subtitle,
      pendingCount: pendingCount,
      failedCount: failedCount,
      lastSyncAt: lastSyncAt,
      isRetryEnabled: false,
      errorMessage: syncState.lastError,
    );
  }

  // 2. OFFLINE (Priority 2)
  if (isOffline) {
    final String subtitle;
    if (pendingCount > 0 && failedCount > 0) {
      subtitle = '$pendingCount changes saved locally • $failedCount failed';
    } else if (pendingCount > 0) {
      subtitle = '$pendingCount changes saved locally';
    } else if (failedCount > 0) {
      subtitle = 'Changes will sync when online • $failedCount failed';
    } else {
      subtitle = 'Changes will sync when connection returns';
    }

    return SyncUiState(
      badgeType: SyncUiBadgeType.offline,
      title: 'Offline',
      subtitle: subtitle,
      pendingCount: pendingCount,
      failedCount: failedCount,
      lastSyncAt: lastSyncAt,
      isRetryEnabled: false,
    );
  }

  // 3. SYNCING (Priority 3)
  if (syncState.status == SyncStatus.syncing) {
    final String subtitle;
    if (pendingCount > 0 && failedCount > 0) {
      subtitle = '$pendingCount changes remaining • $failedCount failed';
    } else if (pendingCount > 0) {
      subtitle = '$pendingCount changes remaining';
    } else if (failedCount > 0) {
      subtitle = 'Syncing in progress • $failedCount failed';
    } else {
      subtitle = 'Syncing in progress...';
    }

    return SyncUiState(
      badgeType: SyncUiBadgeType.syncing,
      title: 'Syncing...',
      subtitle: subtitle,
      pendingCount: pendingCount,
      failedCount: failedCount,
      lastSyncAt: lastSyncAt,
      isRetryEnabled: false,
    );
  }

  // 4. ERROR (Priority 4)
  if (syncState.status == SyncStatus.error) {
    final String subtitle;
    if (pendingCount > 0 && failedCount > 0) {
      subtitle = '$pendingCount changes pending • $failedCount failed';
    } else if (pendingCount > 0) {
      subtitle = '$pendingCount changes pending';
    } else if (failedCount > 0) {
      subtitle = '$failedCount failed operations';
    } else {
      subtitle = syncState.lastError ?? 'Temporary sync failure';
    }

    return SyncUiState(
      badgeType: SyncUiBadgeType.error,
      title: 'Sync issue',
      subtitle: subtitle,
      pendingCount: pendingCount,
      failedCount: failedCount,
      lastSyncAt: lastSyncAt,
      isRetryEnabled: isAuthenticated && isOnline,
      errorMessage: syncState.lastError,
    );
  }

  // 5. ONLINE / IDLE (Priority 5)
  // Non-negotiable invariant: NEVER claim "All changes synced" if failedCount > 0!
  if (failedCount > 0) {
    final String subtitle;
    if (pendingCount > 0) {
      subtitle = '$pendingCount pending • $failedCount failed operations';
    } else {
      subtitle = '$failedCount failed operations';
    }

    return SyncUiState(
      badgeType: SyncUiBadgeType.warning,
      title: 'Sync issue',
      subtitle: subtitle,
      pendingCount: pendingCount,
      failedCount: failedCount,
      lastSyncAt: lastSyncAt,
      isRetryEnabled: pendingCount > 0 && isAuthenticated && isOnline,
    );
  }

  if (pendingCount > 0) {
    return SyncUiState(
      badgeType: SyncUiBadgeType.syncing,
      title: 'Online',
      subtitle: '$pendingCount changes pending',
      pendingCount: pendingCount,
      failedCount: 0,
      lastSyncAt: lastSyncAt,
      isRetryEnabled: isAuthenticated && isOnline,
    );
  }

  // All changes synced
  final syncTimeText = lastSyncAt != null
      ? 'All changes synced • ${_formatTime(lastSyncAt)}'
      : 'All changes synced';

  return SyncUiState(
    badgeType: SyncUiBadgeType.synced,
    title: 'Online',
    subtitle: syncTimeText,
    pendingCount: 0,
    failedCount: 0,
    lastSyncAt: lastSyncAt,
    isRetryEnabled: false,
  );
});

/// Manual retry action provider delegating exclusively to [SyncEngine.syncNow].
///
/// Invariants:
/// - Never calls OutboxProcessor directly.
/// - Never bypasses authentication or connectivity constraints.
/// - Never resets retry_count or regenerates idempotency keys.
final manualSyncActionProvider = Provider<Future<SyncResult> Function()>((ref) {
  return () async {
    final authState = ref.read(globalAuthProvider);
    final connectivity = ref.read(connectivityStatusProvider);

    if (!authState.isAuthenticated ||
        connectivity == ConnectivityStatus.offline) {
      return const SyncResult(
        success: false,
        errorMessage: 'Cannot synchronize while offline or unauthenticated.',
      );
    }

    final engine = ref.read(syncEngineProvider);
    return engine.syncNow();
  };
});
