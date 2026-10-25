import '../../domain/entities/activity_report.dart';
import '../../domain/entities/discharge_progress_log_entity.dart';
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
}

