/// Sync lifecycle statuses observable by Riverpod providers and UI.
enum SyncStatus { idle, syncing, paused, authRequired, error }

/// Result of an authoritative completion reconciliation query.
enum ReconciliationResult { completed, notCompleted, retryableFailure }

/// Result of an executed sync cycle.
class SyncResult {
  const SyncResult({
    required this.success,
    this.processedCount = 0,
    this.successCount = 0,
    this.failedCount = 0,
    this.isAuthRequired = false,
    this.errorMessage,
  });

  final bool success;
  final int processedCount;
  final int successCount;
  final int failedCount;
  final bool isAuthRequired;
  final String? errorMessage;
}

/// State object representing the current sync status and metrics.
class SyncState {
  const SyncState({
    this.status = SyncStatus.idle,
    this.pendingCount = 0,
    this.lastSyncAt,
    this.lastError,
  });

  final SyncStatus status;
  final int pendingCount;
  final DateTime? lastSyncAt;
  final String? lastError;

  SyncState copyWith({
    SyncStatus? status,
    int? pendingCount,
    DateTime? lastSyncAt,
    String? lastError,
  }) {
    return SyncState(
      status: status ?? this.status,
      pendingCount: pendingCount ?? this.pendingCount,
      lastSyncAt: lastSyncAt ?? this.lastSyncAt,
      lastError: lastError ?? this.lastError,
    );
  }
}
