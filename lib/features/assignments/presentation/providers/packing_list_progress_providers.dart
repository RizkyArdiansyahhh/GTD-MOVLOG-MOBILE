import 'package:drift/drift.dart' as drift;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/database/app_database.dart';
import '../../../../core/database/database_provider.dart';
import '../../../../core/sync/sync_providers.dart';
import '../../../auth/presentation/providers/auth_providers.dart';
import '../../../reports/data/repositories/online_report_repository.dart';
import '../../../reports/domain/entities/activity_report.dart';
import '../../../reports/presentation/providers/report_providers.dart';
import '../../domain/entities/packing_list_progress.dart';

typedef CheckpointProgressKey = ({String sessionId, String checkpointId});

/// Fetches authoritative Packing List Progress for any checkpoint (Step 1-4)
/// from Laravel API and merges any unsynced local pending quantity logs.
final checkpointPackingListProgressProvider =
    FutureProvider.autoDispose.family<PackingListProgress?, CheckpointProgressKey>((
      ref,
      key,
    ) async {
      ref.watch(globalAuthProvider.select((s) => s.isAuthenticated));
      final apiClient = ref.watch(apiClientProvider);

      try {
        final res = await apiClient.get<Map<String, dynamic>>(
          '/sessions/${key.sessionId}/checkpoints/${key.checkpointId}/packing-list-progress',
        );
        if (!res.success || res.data == null) return null;

        var progress = PackingListProgress.fromMap(res.data!);

        // Mirror items into Drift & merge any unsynced pending quantity logs
        try {
          final db = ref.read(appDatabaseProvider);
          if (progress.items.isNotEmpty) {
            final nowIso = DateTime.now().toUtc().toIso8601String();
            await db.packingListDao.upsertPackingListItems(
              progress.items
                  .map(
                    (item) => PackingListItemsTableCompanion(
                      id: drift.Value(item.id),
                      shippingSessionId: drift.Value(key.sessionId),
                      lineNo: drift.Value(item.lineNo),
                      itemName: drift.Value(item.itemName),
                      totalQuantity: drift.Value(item.totalQuantity),
                      unit: drift.Value(item.unit),
                      measureType: drift.Value(item.measureType),
                      isActive: drift.Value(item.isActive),
                      updatedAt: drift.Value(nowIso),
                    ),
                  )
                  .toList(),
            );
          }

          final pendingLogs = await db.packingListDao
              .getPendingLogsForCheckpoint(key.sessionId, key.checkpointId);
          if (pendingLogs.isNotEmpty) {
            final deltas = <String, double>{};
            for (final log in pendingLogs) {
              deltas[log.packingListItemId] =
                  (deltas[log.packingListItemId] ?? 0.0) + log.quantity;
            }
            progress = progress.mergePendingDeltas(deltas);
          }
        } catch (_) {
          // Non-fatal if local DB is not overridden in widget tests
        }

        return progress;
      } catch (_) {
        return null;
      }
    });

/// Fetches allocation summary (Total Packing List, Allocated, Remaining) for Add Armada form.
final sessionAllocationSummaryProvider =
    FutureProvider.family<AllocationSummary?, CheckpointProgressKey>((
      ref,
      key,
    ) async {
      ref.watch(globalAuthProvider.select((s) => s.isAuthenticated));
      final apiClient = ref.watch(apiClientProvider);

      try {
        final res = await apiClient.get<Map<String, dynamic>>(
          '/sessions/${key.sessionId}/checkpoints/${key.checkpointId}/allocation-summary',
        );
        if (!res.success || res.data == null) return null;
        return AllocationSummary.fromMap(res.data!);
      } catch (_) {
        return null;
      }
    });

/// Fetches checkpoint-level general report in both Online-Only and Offline-First modes.
final checkpointGeneralReportProvider =
    FutureProvider.family<ActivityReport?, CheckpointProgressKey>((
      ref,
      arg,
    ) async {
      final repository = ref.watch(reportRepositoryProvider);
      if (repository is OnlineReportRepository) {
        return repository.fetchGeneralReport(
          sessionId: arg.sessionId,
          checkpointId: arg.checkpointId,
        );
      }
      return repository.watchGeneralReport(arg.checkpointId).first;
    });
