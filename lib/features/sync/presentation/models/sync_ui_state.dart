/// Visual badge category indicating the primary sync/network status for the UI.
enum SyncUiBadgeType { authRequired, offline, syncing, error, warning, synced }

/// Immutable presentation model representing user-facing sync, connectivity, and outbox state.
class SyncUiState {
  const SyncUiState({
    required this.badgeType,
    required this.title,
    required this.subtitle,
    this.pendingCount = 0,
    this.failedCount = 0,
    this.lastSyncAt,
    this.isRetryEnabled = false,
    this.errorMessage,
  });

  /// High-level badge category for coloring and icon selection.
  final SyncUiBadgeType badgeType;

  /// Primary banner header title (e.g. "Online", "Offline", "Syncing...", "Sign in required", "Sync issue").
  final String title;

  /// Secondary explanatory subtitle describing outbox status or instructions.
  final String subtitle;

  /// Authoritative count of pending + in-flight operations from SQLite.
  final int pendingCount;

  /// Authoritative count of permanently failed operations from SQLite.
  final int failedCount;

  /// Ephemeral timestamp of the most recent successful sync in the current app session.
  final DateTime? lastSyncAt;

  /// Whether manual retry action is safe and permitted.
  final bool isRetryEnabled;

  /// Optional error message from last sync failure.
  final String? errorMessage;

  bool get hasFailures => failedCount > 0;
  bool get hasPending => pendingCount > 0;
  bool get isSyncing => badgeType == SyncUiBadgeType.syncing;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is SyncUiState &&
          runtimeType == other.runtimeType &&
          badgeType == other.badgeType &&
          title == other.title &&
          subtitle == other.subtitle &&
          pendingCount == other.pendingCount &&
          failedCount == other.failedCount &&
          lastSyncAt == other.lastSyncAt &&
          isRetryEnabled == other.isRetryEnabled &&
          errorMessage == other.errorMessage;

  @override
  int get hashCode => Object.hash(
    badgeType,
    title,
    subtitle,
    pendingCount,
    failedCount,
    lastSyncAt,
    isRetryEnabled,
    errorMessage,
  );

  @override
  String toString() {
    return 'SyncUiState(badgeType: $badgeType, title: $title, subtitle: $subtitle, pendingCount: $pendingCount, failedCount: $failedCount, lastSyncAt: $lastSyncAt, isRetryEnabled: $isRetryEnabled)';
  }
}
