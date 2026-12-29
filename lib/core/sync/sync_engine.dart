import 'dart:async';

import '../database/app_database.dart';
import '../network/api_client.dart';
import 'outbox_processor.dart';
import 'sync_types.dart';

/// High-level coordinator managing synchronization lifecycle, pause/resume, and observable state.
class SyncEngine {
  SyncEngine({
    required OutboxProcessor outboxProcessor,
    required AppDatabase db,
    required ApiClient apiClient,
    this.enabled = true,
  }) : _outboxProcessor = outboxProcessor,
       _db = db,
       _apiClient = apiClient {
    if (enabled) {
      _initPendingCount();
    }
  }

  final OutboxProcessor _outboxProcessor;
  final AppDatabase _db;
  final ApiClient _apiClient;
  final bool enabled;

  final _stateController = StreamController<SyncState>.broadcast();
  SyncState _currentState = const SyncState();

  Stream<SyncState> get stateStream => _stateController.stream;
  SyncState get currentState => _currentState;

  void _emit(SyncState newState) {
    _currentState = newState;
    if (!_stateController.isClosed) {
      _stateController.add(_currentState);
    }
  }

  Future<void> _initPendingCount() async {
    final pending = await _db.outboxOperationsDao.getPendingOperations();
    _emit(_currentState.copyWith(pendingCount: pending.length));
  }

  /// Sets or updates the active Sanctum Bearer token on the ApiClient.
  /// If sync was paused due to auth requirement, restoring a valid token resumes sync.
  void setAuthToken(String? token) {
    _apiClient.setAuthToken(token);
    if (_currentState.status == SyncStatus.authRequired &&
        token != null &&
        token.isNotEmpty) {
      _emit(_currentState.copyWith(status: SyncStatus.idle));
      syncNow();
    }
  }

  /// Manually triggers an outbox processing cycle.
  Future<SyncResult> syncNow() async {
    if (!enabled) {
      return const SyncResult(success: true);
    }
    if (_currentState.status == SyncStatus.paused) {
      return const SyncResult(
        success: false,
        errorMessage: 'Synchronization is currently paused.',
      );
    }

    if (_currentState.status == SyncStatus.authRequired &&
        (_apiClient.authToken == null || _apiClient.authToken!.isEmpty)) {
      return const SyncResult(
        success: false,
        isAuthRequired: true,
        errorMessage: 'Authentication token is required to synchronize.',
      );
    }

    _emit(_currentState.copyWith(status: SyncStatus.syncing));

    final result = await _outboxProcessor.processOutbox();

    final remainingPending = await _db.outboxOperationsDao
        .getPendingOperations();
    final now = DateTime.now().toUtc();

    if (result.isAuthRequired) {
      _emit(
        _currentState.copyWith(
          status: SyncStatus.authRequired,
          pendingCount: remainingPending.length,
          lastError: result.errorMessage,
        ),
      );
    } else if (!result.success) {
      _emit(
        _currentState.copyWith(
          status: SyncStatus.error,
          pendingCount: remainingPending.length,
          lastError: result.errorMessage,
          lastSyncAt: now,
        ),
      );
    } else {
      _emit(
        _currentState.copyWith(
          status: SyncStatus.idle,
          pendingCount: remainingPending.length,
          lastError: null,
          lastSyncAt: now,
        ),
      );
    }

    return result;
  }

  /// Pauses automated and immediate synchronization.
  void pause() {
    _emit(_currentState.copyWith(status: SyncStatus.paused));
  }

  /// Resumes synchronization and immediately processes pending operations.
  Future<SyncResult> resume() async {
    if (!enabled) {
      return const SyncResult(success: true);
    }
    _emit(_currentState.copyWith(status: SyncStatus.idle));
    return syncNow();
  }

  void dispose() {
    _stateController.close();
  }
}
