import '../entities/activity_report.dart';
import '../entities/discharge_progress_log_entity.dart';
import '../entities/packing_list_item.dart';

/// Abstract domain repository contract for Activity Reports.
abstract class ReportRepository {
  /// Fetches the report draft for a specific assignment and activity ID.
  Future<ActivityReport> getReportDraft(String assignmentId, String activityId);

  /// Fetches report draft strictly for a specific checkpoint and movement.
  Future<ActivityReport?> getReportByCheckpointAndMovement(
    String checkpointId,
    String movementId,
  );

  /// Reactive stream watching the report draft.
  Stream<ActivityReport?> watchReportDraft(
    String assignmentId,
    String activityId,
  );

  /// Reactive stream watching the general report for a specific checkpoint.
  Stream<ActivityReport?> watchGeneralReport(String checkpointId);

  /// Submits the activity report.
  Future<bool> submitReport(ActivityReport report);

  /// Atomically updates report draft, dynamic field values, and coalesces SAVE_REPORT_DRAFT outbox.
  Future<void> saveReportDraft({
    required String sessionId,
    required String checkpointId,
    required String movementId,
    required String reportId,
    Map<String, dynamic> fieldValues = const {},
    String? notes,
    double? latitude,
    double? longitude,
    String? actionKey,
  });

  /// Atomically persists photo slot metadata and enqueues UPLOAD_PHOTO outbox.
  Future<void> savePhotoMetadata({
    required String sessionId,
    required String checkpointId,
    required String movementId,
    required String reportId,
    required String fieldKey,
    required String localFilePath,
    String? caption,
    String? actionKey,
    String? clientEventId,
    double? latitude,
    double? longitude,
    String? capturedAt,
    bool allowMultiple = false,
  });

  /// Atomically flags report with is_pending_completion = true and enqueues COMPLETE_REPORT outbox.
  Future<void> requestReportCompletion({
    required String sessionId,
    required String checkpointId,
    required String movementId,
    required String reportId,
  });

  /// Pulls latest report details, dynamic field values, and photos from server and selectively merges into local cache.
  Future<void> refreshReport({
    required String sessionId,
    required String checkpointId,
    required String movementId,
  });

  /// Pulls latest discharge progress logs from server and selectively merges into local SQLite cache.
  Future<void> refreshDischargeProgress({
    required String sessionId,
    required String checkpointId,
    required String movementId,
  });

  /// Checks whether an outbox operation for this report encountered an OCC conflict (HTTP 409).
  Future<String?> checkVersionConflict({
    required String checkpointId,
    required String movementId,
  });

  /// Records repeated discharge progress quantity and enqueues RECORD_DISCHARGE_PROGRESS outbox.
  Future<void> recordDischargeProgress({
    required String sessionId,
    required String checkpointId,
    required String movementId,
    required double quantity,
    DateTime? eventAt,
    String? notes,
    String? clientEventId,
  });

  /// Reactive stream of discharge progress logs for a specific movement.
  Stream<List<DischargeProgressLogEntity>> watchDischargeProgressLogs(
    String movementId,
  );

  /// Retrieves cached discharge progress logs for a specific movement.
  Future<List<DischargeProgressLogEntity>> getDischargeProgressLogs(
    String movementId,
  );

  /// Retrieves valid cargo/packing list items for the session (with offline fallback).
  Future<List<PackingListItem>> getPackingListItems(
    String sessionId,
  );
}

