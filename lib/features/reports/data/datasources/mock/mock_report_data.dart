import '../../../../assignments/data/datasources/mock/mock_assignment_data.dart';
import '../../../domain/entities/activity_report.dart';
import '../../../domain/entities/template_snapshot.dart';

/// Isolated mock fixtures for Activity Reports.
abstract class MockReportData {
  static ActivityReport createDraft(String assignmentId, String activityId) {
    return ActivityReport(
      assignmentId: assignmentId,
      activityId: activityId,
      activityTitle: 'Tongkang Maju Jaya',
      assignmentNumber: 'OPS-JKT-09241',
      location: 'Pelabuhan Tanjung Priok, Dermaga 12',
      reportDate: '15 Aug 2026, 14:30 WIB',
      notes: '',
      status: 'draft',
      templateSnapshot: TemplateSnapshot.fromJsonString(
        MockAssignmentData.step1TemplateSnapshot,
      ),
    );
  }
}
