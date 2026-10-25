import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/database/database_provider.dart';
import '../../../../core/sync/sync_providers.dart';
import '../../data/repositories/offline_report_repository.dart';
import '../../domain/entities/activity_report.dart';
import '../../domain/entities/discharge_progress_log_entity.dart';
import '../../domain/entities/packing_list_item.dart';
import '../../domain/repositories/report_repository.dart';

/// Provider for [ReportRepository] interface, defaulting to [OfflineReportRepository].
final reportRepositoryProvider = Provider<ReportRepository>((ref) {
  final db = ref.watch(appDatabaseProvider);
  final apiClient = ref.watch(apiClientProvider);
  return OfflineReportRepository(db, apiClient: apiClient);
});

/// Family FutureProvider fetching report draft for assignmentId & activityId.
final reportDraftProvider =
    FutureProvider.family<
      ActivityReport,
      ({String assignmentId, String activityId})
    >((ref, arg) async {
      final repository = ref.watch(reportRepositoryProvider);
      return repository.getReportDraft(arg.assignmentId, arg.activityId);
    });

/// Reactive stream provider for general report of a checkpoint.
final generalReportStreamProvider =
    StreamProvider.family<ActivityReport?, String>((ref, checkpointId) {
  final repository = ref.watch(reportRepositoryProvider);
  return repository.watchGeneralReport(checkpointId);
});

/// Reactive stream provider for discharge progress logs of a movement.
final dischargeProgressLogsStreamProvider =
    StreamProvider.family<List<DischargeProgressLogEntity>, String>((ref, movementId) {
  final repository = ref.watch(reportRepositoryProvider);
  return repository.watchDischargeProgressLogs(movementId);
});

/// Future provider for discharge progress logs of a movement.
final dischargeProgressLogsFutureProvider =
    FutureProvider.family<List<DischargeProgressLogEntity>, String>((ref, movementId) {
  final repository = ref.watch(reportRepositoryProvider);
  return repository.getDischargeProgressLogs(movementId);
});

/// Future provider for packing list items of a shipping session.
final packingListItemsProvider =
    FutureProvider.family<List<PackingListItem>, String>((ref, sessionId) {
  final repository = ref.watch(reportRepositoryProvider);
  return repository.getPackingListItems(sessionId);
});

/// StateNotifier for handling report submission UI states.
class ReportSubmissionNotifier extends StateNotifier<AsyncValue<bool?>> {
  ReportSubmissionNotifier(this._repository) : super(const AsyncData(null));

  final ReportRepository _repository;

  void reset() {
    state = const AsyncData(null);
  }

  Future<bool> submitReport(ActivityReport report) async {
    state = const AsyncLoading();

    try {
      final success = await _repository.submitReport(report);
      state = AsyncData(success);
      return success;
    } catch (e, stack) {
      state = AsyncError(e, stack);
      return false;
    }
  }
}

final reportSubmissionNotifierProvider =
    StateNotifierProvider<ReportSubmissionNotifier, AsyncValue<bool?>>((ref) {
      final repository = ref.watch(reportRepositoryProvider);
      return ReportSubmissionNotifier(repository);
    });

