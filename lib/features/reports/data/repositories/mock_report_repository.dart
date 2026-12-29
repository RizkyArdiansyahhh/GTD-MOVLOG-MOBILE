import '../../domain/entities/activity_report.dart';
import '../../domain/entities/discharge_progress_log_entity.dart';
import '../../domain/entities/discharge_session_entity.dart';
import '../../domain/entities/pbm_trip_entity.dart';
import '../../domain/entities/packing_list_item.dart';
import '../../domain/repositories/report_repository.dart';
import '../datasources/mock/mock_report_data.dart';

/// Concrete mock implementation of [ReportRepository].
class MockReportRepository implements ReportRepository {
  MockReportRepository({this.shouldThrowError = false});

  final bool shouldThrowError;

  @override
  Future<ActivityReport> getReportDraft(
    String assignmentId,
    String activityId,
  ) async {
    await Future.delayed(const Duration(milliseconds: 600));

    if (shouldThrowError) {
      throw Exception('Unable to load report draft. Please check connection.');
    }

    return MockReportData.createDraft(assignmentId, activityId);
  }

  @override
  Future<bool> submitReport(ActivityReport report) async {
    await Future.delayed(const Duration(milliseconds: 600));

    if (shouldThrowError) {
      throw Exception('Unable to submit activity report. Please try again.');
    }

    return true;
  }

  @override
  Future<ActivityReport?> getReportByCheckpointAndMovement(
    String checkpointId,
    String movementId,
  ) async {
    return MockReportData.createDraft('mock_session', checkpointId);
  }

  @override
  Stream<ActivityReport?> watchReportDraft(
    String assignmentId,
    String activityId,
  ) {
    return Stream.value(MockReportData.createDraft(assignmentId, activityId));
  }

  @override
  Stream<ActivityReport?> watchGeneralReport(String checkpointId) {
    return Stream.value(null);
  }

  @override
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
  }) async {}

  @override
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
  }) async {}

  @override
  Future<void> requestReportCompletion({
    required String sessionId,
    required String checkpointId,
    required String movementId,
    required String reportId,
  }) async {}

  @override
  Future<void> refreshReport({
    required String sessionId,
    required String checkpointId,
    required String movementId,
  }) async {}

  @override
  Future<String?> checkVersionConflict({
    required String checkpointId,
    required String movementId,
  }) async => null;

  @override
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
  }) async {}

  @override
  Future<void> refreshDischargeProgress({
    required String sessionId,
    required String checkpointId,
    required String movementId,
  }) async {}

  @override
  Stream<List<DischargeProgressLogEntity>> watchDischargeProgressLogs(
    String movementId,
  ) {
    return Stream.value([]);
  }

  @override
  Future<List<DischargeProgressLogEntity>> getDischargeProgressLogs(
    String movementId,
  ) async {
    return [];
  }

  @override
  Future<List<PackingListItem>> getPackingListItems(
    String sessionId,
  ) async {
    return [
      const PackingListItem(
        id: 'mock-cargo-1',
        label: 'Muatan Utama (1,000 TON)',
        rawName: 'Muatan Utama',
        quantity: 1000.0,
        unit: 'TON',
      ),
    ];
  }

  @override
  bool get supportsDischargeSessions => true;

  @override
  Future<DischargeSessionsOverviewEntity> getDischargeSessions({
    required String sessionId,
    required String checkpointId,
    required String movementId,
  }) async {
    return const DischargeSessionsOverviewEntity(
      bongkarStatus: 'NOT_STARTED',
      canFinishBongkar: false,
      canReopenBongkar: false,
      totalQuantity: 0.0,
      sessions: [],
    );
  }

  @override
  Future<DischargeSessionActionResult> createDischargeSession({
    required String sessionId,
    required String checkpointId,
    required String movementId,
    List<Map<String, dynamic>> items = const [],
    String? notes,
    String? clientEventId,
  }) async {
    return DischargeSessionActionResult(
      session: DischargeSessionEntity(
        id: 'mock-ds-1',
        sessionNumber: 1,
        status: 'OPEN',
        isVoided: false,
        source: 'session_api',
        version: 1,
        startedAt: DateTime.now(),
        endedAt: null,
        notes: notes,
        totalQuantity: 0.0,
        openedByName: 'Mock PIC',
        closedByName: null,
        voidedByName: null,
        voidReason: null,
        reopenedByName: null,
        reopenReason: null,
        summary: const [],
        items: const [],
        photos: const [],
      ),
      bongkarStatus: 'IN_PROGRESS',
    );
  }

  @override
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
  }) async {
    return createDischargeSession(
      sessionId: sessionId,
      checkpointId: checkpointId,
      movementId: movementId,
      notes: notes,
    );
  }

  @override
  Future<DischargeSessionActionResult> closeDischargeSession({
    required String sessionId,
    required String checkpointId,
    required String movementId,
    required String dischargeSessionId,
    required int baseVersion,
  }) async {
    return DischargeSessionActionResult(
      session: DischargeSessionEntity(
        id: dischargeSessionId,
        sessionNumber: 1,
        status: 'CLOSED',
        isVoided: false,
        source: 'session_api',
        version: baseVersion + 1,
        startedAt: DateTime.now(),
        endedAt: DateTime.now(),
        notes: null,
        totalQuantity: 0.0,
        openedByName: 'Mock PIC',
        closedByName: 'Mock PIC',
        voidedByName: null,
        voidReason: null,
        reopenedByName: null,
        reopenReason: null,
        summary: const [],
        items: const [],
        photos: const [],
      ),
      bongkarStatus: 'IN_PROGRESS',
    );
  }

  @override
  Future<DischargeSessionActionResult> voidDischargeSession({
    required String sessionId,
    required String checkpointId,
    required String movementId,
    required String dischargeSessionId,
    required int baseVersion,
    required String voidReason,
  }) async {
    return DischargeSessionActionResult(
      session: DischargeSessionEntity(
        id: dischargeSessionId,
        sessionNumber: 1,
        status: 'OPEN',
        isVoided: true,
        source: 'session_api',
        version: baseVersion + 1,
        startedAt: DateTime.now(),
        endedAt: null,
        notes: null,
        totalQuantity: 0.0,
        openedByName: 'Mock PIC',
        closedByName: null,
        voidedByName: 'Mock PIC',
        voidReason: voidReason,
        reopenedByName: null,
        reopenReason: null,
        summary: const [],
        items: const [],
        photos: const [],
      ),
      bongkarStatus: 'IN_PROGRESS',
    );
  }

  @override
  Future<String> finishBongkar({
    required String sessionId,
    required String checkpointId,
    required String movementId,
  }) async =>
      'FINISHED';

  @override
  Future<String> reopenBongkar({
    required String sessionId,
    required String checkpointId,
    required String movementId,
    required String reopenReason,
  }) async =>
      'IN_PROGRESS';

  @override
  Future<DischargeSessionPhotoEntity> uploadDischargeSessionPhoto({
    required String sessionId,
    required String checkpointId,
    required String movementId,
    required String dischargeSessionId,
    required String fieldKey,
    required String filePath,
    String? caption,
  }) async {
    return DischargeSessionPhotoEntity(
      id: 'mock-photo-1',
      fieldKey: fieldKey,
      photoUrl: filePath,
      caption: caption,
      takenAt: DateTime.now(),
      lateUpload: false,
    );
  }

  @override
  Future<PbmTripsOverviewEntity> getPbmTrips({
    required String sessionId,
    required String checkpointId,
  }) async =>
      const PbmTripsOverviewEntity(ciqpCleared: true, trips: []);

  @override
  Future<PbmTripEntity> createPbmTrip({
    required String sessionId,
    required String checkpointId,
    String? clientEventId,
    String? notes,
  }) async =>
      PbmTripEntity(
        id: 'mock-pbm-1',
        sessionCheckpointId: checkpointId,
        tripNo: 1,
        status: 'in_progress',
        notes: notes,
      );

  @override
  Future<PbmTripEntity> recordPbmMilestone({
    required String sessionId,
    required String checkpointId,
    required String tripId,
    required String milestone,
    required double latitude,
    required double longitude,
    DateTime? eventAt,
  }) async =>
      PbmTripEntity(
        id: tripId,
        sessionCheckpointId: checkpointId,
        tripNo: 1,
        status: milestone == 'onboard' ? 'completed' : 'in_progress',
      );

  @override
  Future<PbmTripEntity> voidPbmTrip({
    required String sessionId,
    required String checkpointId,
    required String tripId,
    required String reason,
  }) async =>
      PbmTripEntity(
        id: tripId,
        sessionCheckpointId: checkpointId,
        tripNo: 1,
        status: 'void',
        voidReason: reason,
      );
}

