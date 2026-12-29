import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../database/database_provider.dart';
import '../network/api_client.dart';
import 'outbox_processor.dart';
import 'sync_engine.dart';
import 'sync_types.dart';

/// Temporary architectural flag disabling legacy SQLite/Outbox synchronization
/// until PowerSync is adopted.
const bool kOnlineOnlyMode = true;

/// Provider for the configured API base URL.
final apiBaseUrlProvider = Provider<String>((ref) {
  return ApiClient.defaultBaseUrl;
});

/// Provider for [ApiClient].
final apiClientProvider = Provider<ApiClient>((ref) {
  final baseUrl = ref.watch(apiBaseUrlProvider);
  return ApiClient(baseUrl: baseUrl);
});

/// Provider for [OutboxProcessor].
final outboxProcessorProvider = Provider<OutboxProcessor>((ref) {
  final db = ref.watch(appDatabaseProvider);
  final apiClient = ref.watch(apiClientProvider);
  return OutboxProcessor(db: db, apiClient: apiClient);
});

/// Provider for [SyncEngine] coordinator.
final syncEngineProvider = Provider<SyncEngine>((ref) {
  final db = ref.watch(appDatabaseProvider);
  final apiClient = ref.watch(apiClientProvider);
  final processor = ref.watch(outboxProcessorProvider);
  final engine = SyncEngine(
    outboxProcessor: processor,
    db: db,
    apiClient: apiClient,
    enabled: !kOnlineOnlyMode,
  );

  ref.onDispose(() {
    engine.dispose();
  });

  return engine;
});

/// StreamProvider exposing reactive [SyncState].
final syncStateProvider = StreamProvider<SyncState>((ref) {
  if (kOnlineOnlyMode) {
    return Stream.value(const SyncState(status: SyncStatus.idle));
  }
  final engine = ref.watch(syncEngineProvider);
  return engine.stateStream;
});

/// StreamProvider exposing the live count of pending and in-flight outbox operations.
final pendingOutboxCountProvider = StreamProvider<int>((ref) {
  if (kOnlineOnlyMode) {
    return Stream.value(0);
  }
  final db = ref.watch(appDatabaseProvider);
  return db.outboxOperationsDao.watchPendingCount();
});

/// StreamProvider exposing the live count of permanently failed outbox operations.
final failedOutboxCountProvider = StreamProvider<int>((ref) {
  if (kOnlineOnlyMode) {
    return Stream.value(0);
  }
  final db = ref.watch(appDatabaseProvider);
  return db.outboxOperationsDao.watchFailedCount();
});
