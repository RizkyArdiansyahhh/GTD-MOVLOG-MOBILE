import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/sync/sync_providers.dart';
import '../../data/repositories/online_report_repository.dart';
import '../../domain/entities/activity_report.dart';
import '../../domain/entities/discharge_progress_log_entity.dart';
import '../../domain/entities/discharge_session_entity.dart';
import '../../domain/entities/packing_list_item.dart';
import '../../domain/repositories/report_repository.dart';

/// Provider for [ReportRepository] interface using Online-Only API repository.
final reportRepositoryProvider = Provider<ReportRepository>((ref) {
  final apiClient = ref.watch(apiClientProvider);
  return OnlineReportRepository(apiClient);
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

/// FutureProvider fetching the general checkpoint report live from Laravel API.
final onlineGeneralReportProvider =
    FutureProvider.family<
      ActivityReport?,
      ({String sessionId, String checkpointId})
    >((ref, arg) async {
      final repository = ref.watch(reportRepositoryProvider);
      if (repository is OnlineReportRepository) {
        return repository.fetchGeneralReport(
          sessionId: arg.sessionId,
          checkpointId: arg.checkpointId,
        );
      }
      return repository.watchGeneralReport(arg.checkpointId).first;
    });

/// Legacy stream provider kept for interface compatibility.
final generalReportStreamProvider =
    StreamProvider.family<ActivityReport?, String>((ref, checkpointId) {
  final repository = ref.watch(reportRepositoryProvider);
  return repository.watchGeneralReport(checkpointId);
});

/// FutureProvider fetching live discharge progress logs from Laravel API.
final onlineDischargeProgressLogsProvider =
    FutureProvider.family<
      List<DischargeProgressLogEntity>,
      ({String sessionId, String checkpointId, String movementId})
    >((ref, arg) async {
      final repository = ref.watch(reportRepositoryProvider);
      if (repository is OnlineReportRepository) {
        return repository.fetchDischargeProgressLogs(
          sessionId: arg.sessionId,
          checkpointId: arg.checkpointId,
          movementId: arg.movementId,
        );
      }
      try {
        await repository.refreshDischargeProgress(
          sessionId: arg.sessionId,
          checkpointId: arg.checkpointId,
          movementId: arg.movementId,
        );
      } catch (_) {
        // Keep graceful offline/mock fallback
      }
      final existing = await repository.getDischargeProgressLogs(arg.movementId);
      if (existing.isNotEmpty) {
        return existing;
      }
      return repository.watchDischargeProgressLogs(arg.movementId).first;
    });

/// Legacy stream provider kept for test compatibility.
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

/// Future provider for per-session discharge reports (Tongkang Step 1 & Step 2).
final dischargeSessionsOverviewProvider = FutureProvider.autoDispose.family<
    DischargeSessionsOverviewEntity,
    ({String sessionId, String checkpointId, String movementId})>((ref, arg) async {
  final repository = ref.watch(reportRepositoryProvider);
  return repository.getDischargeSessions(
    sessionId: arg.sessionId,
    checkpointId: arg.checkpointId,
    movementId: arg.movementId,
  );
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

