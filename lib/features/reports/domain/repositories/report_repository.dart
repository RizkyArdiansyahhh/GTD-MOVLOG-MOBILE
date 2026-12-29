import '../entities/activity_report.dart';
import '../entities/discharge_progress_log_entity.dart';
import '../entities/discharge_session_entity.dart';
import '../entities/pbm_trip_entity.dart';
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
    bool isDraft = false,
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
    String? packingListItemId,
    String? unit,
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

  // ── Per-Session Discharge Reports (Tongkang Step 1 & Step 2) ──────────────

  /// Whether this repository implementation supports per-session discharge reports.
  bool get supportsDischargeSessions => true;

  Future<DischargeSessionsOverviewEntity> getDischargeSessions({
    required String sessionId,
    required String checkpointId,
    required String movementId,
  });

  Future<DischargeSessionActionResult> createDischargeSession({
    required String sessionId,
    required String checkpointId,
    required String movementId,
    List<Map<String, dynamic>> items = const [],
    String? notes,
    String? clientEventId,
  });

  Future<DischargeSessionActionResult> updateDischargeSessionItems({
    required String sessionId,
    required String checkpointId,
    required String movementId,
    required String dischargeSessionId,
    required int baseVersion,
    List<Map<String, dynamic>> addItems = const [],
    List<Map<String, dynamic>> replaceItems = const [],
    List<String> removeLogIds = const [],
    String? notes,
  });

  Future<DischargeSessionActionResult> closeDischargeSession({
    required String sessionId,
    required String checkpointId,
    required String movementId,
    required String dischargeSessionId,
    required int baseVersion,
  });

  Future<DischargeSessionActionResult> voidDischargeSession({
    required String sessionId,
    required String checkpointId,
    required String movementId,
    required String dischargeSessionId,
    required int baseVersion,
    required String voidReason,
  });

  Future<String> finishBongkar({
    required String sessionId,
    required String checkpointId,
    required String movementId,
  });

  Future<String> reopenBongkar({
    required String sessionId,
    required String checkpointId,
    required String movementId,
    required String reopenReason,
  });

  Future<DischargeSessionPhotoEntity> uploadDischargeSessionPhoto({
    required String sessionId,
    required String checkpointId,
    required String movementId,
    required String dischargeSessionId,
    required String fieldKey,
    required String filePath,
    String? caption,
  });

  // ── PBM Trips (Step 1 Multi-Trip Tracking) ────────────────────────────────

  Future<PbmTripsOverviewEntity> getPbmTrips({
    required String sessionId,
    required String checkpointId,
  }) => throw UnimplementedError('getPbmTrips is not supported');

  Future<PbmTripEntity> createPbmTrip({
    required String sessionId,
    required String checkpointId,
    String? clientEventId,
    String? notes,
  }) => throw UnimplementedError('createPbmTrip is not supported');

  Future<PbmTripEntity> recordPbmMilestone({
    required String sessionId,
    required String checkpointId,
    required String tripId,
    required String milestone,
    required double latitude,
    required double longitude,
    DateTime? eventAt,
  }) => throw UnimplementedError('recordPbmMilestone is not supported');

  Future<PbmTripEntity> voidPbmTrip({
    required String sessionId,
    required String checkpointId,
    required String tripId,
    required String reason,
  }) => throw UnimplementedError('voidPbmTrip is not supported');
}

