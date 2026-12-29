import 'package:flutter_test/flutter_test.dart';
import 'package:gtd_mobile_app/features/reports/domain/entities/activity_report.dart';

void main() {
  group('Tanggal Surat Jalan (delivery_note_date) Entity', () {
    test('ActivityReport preserves deliveryNoteDate and copyWith updates it', () {
      const report = ActivityReport(
        assignmentId: 'sess-1',
        activityId: 'mov-1',
        activityTitle: 'Surat Jalan',
        assignmentNumber: 'SHP-001',
        location: 'Balikpapan',
        reportDate: '2026-12-24',
        deliveryNoteDate: '2026-12-24',
        fieldValues: {
          'nomor_surat_jalan': 'DO-001',
          'delivery_note_date': '2026-12-24',
        },
      );

      expect(report.deliveryNoteDate, '2026-12-24');
      expect(report.fieldValues['delivery_note_date'], '2026-12-24');

      final updated = report.copyWith(deliveryNoteDate: '2026-12-25');
      expect(updated.deliveryNoteDate, '2026-12-25');
    });
  });
}
