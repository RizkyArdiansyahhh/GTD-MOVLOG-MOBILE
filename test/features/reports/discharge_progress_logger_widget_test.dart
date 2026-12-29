import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gtd_mobile_app/core/theme/app_theme.dart';
import 'package:gtd_mobile_app/features/reports/data/repositories/mock_report_repository.dart';
import 'package:gtd_mobile_app/features/reports/domain/entities/discharge_progress_log_entity.dart';
import 'package:gtd_mobile_app/features/reports/presentation/providers/report_providers.dart';
import 'package:gtd_mobile_app/features/reports/presentation/widgets/discharge_progress_logger_widget.dart';

class _MockRepoWithLogs extends MockReportRepository {
  final List<DischargeProgressLogEntity> logs;
  _MockRepoWithLogs(this.logs);

  @override
  Stream<List<DischargeProgressLogEntity>> watchDischargeProgressLogs(String movementId) {
    return Stream.value(logs);
  }
}

Widget _wrap(Widget child, [MockReportRepository? repo]) {
  final repository = repo ?? MockReportRepository();
  return ProviderScope(
    overrides: [
      reportRepositoryProvider.overrideWithValue(repository),
    ],
    child: MaterialApp(
      theme: AppTheme.lightTheme,
      home: Scaffold(body: SingleChildScrollView(child: child)),
    ),
  );
}

void main() {
  group('DischargeProgressLoggerWidget Tests', () {
    testWidgets('Renders empty state when no logs recorded', (
      WidgetTester tester,
    ) async {
      final repo = MockReportRepository();

      await tester.pumpWidget(
        _wrap(
          const DischargeProgressLoggerWidget(
            sessionId: 'session-001',
            checkpointId: 'cp-001',
            movementId: 'mv-001',
            allocatedQuantity: 1000.0,
            unit: 'TON',
          ),
          repo,
        ),
      );

      await tester.pumpAndSettle();

      expect(find.text('PROGRESS PEMBONGKARAN (REPEATED LOGS)'), findsOneWidget);
      expect(find.text('0.0 / 1000.0 TON'), findsOneWidget);
      expect(find.text('0.0%'), findsOneWidget);
      expect(find.text('Catat Progress Bongkar Baru'), findsOneWidget);
      expect(find.textContaining('RIWAYAT CATATAN BONGKAR'), findsNothing);
    });

    testWidgets('Renders progress bar, allocated tonnage, and existing logs', (
      WidgetTester tester,
    ) async {
      final repo = _MockRepoWithLogs([
        const DischargeProgressLogEntity(
          id: 'log-1',
          shippingSessionId: 'session-001',
          movementId: 'mv-001',
          reportId: 'rep-001',
          quantity: 250.0,
          eventAt: '2026-09-15T10:00:00Z',
          notes: 'Bongkar Tahap 1 - Palka 1',
        ),
        const DischargeProgressLogEntity(
          id: 'log-2',
          shippingSessionId: 'session-001',
          movementId: 'mv-001',
          reportId: 'rep-001',
          quantity: 200.0,
          eventAt: '2026-09-15T12:00:00Z',
          notes: 'Bongkar Tahap 2 - Palka 2',
        ),
      ]);

      await tester.pumpWidget(
        _wrap(
          const DischargeProgressLoggerWidget(
            sessionId: 'session-001',
            checkpointId: 'cp-001',
            movementId: 'mv-001',
            allocatedQuantity: 1000.0,
            unit: 'TON',
          ),
          repo,
        ),
      );

      await tester.pumpAndSettle();

      // Check header and labels
      expect(find.text('PROGRESS PEMBONGKARAN (REPEATED LOGS)'), findsOneWidget);
      expect(find.text('450.0 / 1000.0 TON'), findsOneWidget);
      expect(find.text('45.0%'), findsOneWidget);
      expect(find.text('Catat Progress Bongkar Baru'), findsOneWidget);
      expect(find.text('RIWAYAT CATATAN BONGKAR (2)'), findsOneWidget);
      expect(find.text('+250.0 TON'), findsOneWidget);
      expect(find.text('+200.0 TON'), findsOneWidget);
      expect(find.text('Bongkar Tahap 1 - Palka 1'), findsOneWidget);
      expect(find.text('Bongkar Tahap 2 - Palka 2'), findsOneWidget);
    });

    testWidgets('Tapping Catat Progress Bongkar Baru opens modal bottom sheet', (
      WidgetTester tester,
    ) async {
      final repo = MockReportRepository();

      await tester.pumpWidget(
        _wrap(
          const DischargeProgressLoggerWidget(
            sessionId: 'session-001',
            checkpointId: 'cp-001',
            movementId: 'mv-001',
            allocatedQuantity: 1000.0,
            unit: 'TON',
          ),
          repo,
        ),
      );

      await tester.pumpAndSettle();

      final addBtn = find.text('Catat Progress Bongkar Baru');
      await tester.ensureVisible(addBtn);
      await tester.tap(addBtn);
      await tester.pumpAndSettle();

      // Verify bottom sheet modal opened
      expect(find.text('Catat Progress Bongkar'), findsOneWidget);
      expect(find.text('JUMLAH TONASE (TON)'), findsOneWidget);
      expect(find.text('CATATAN PEMBONGKARAN (OPSIONAL)'), findsOneWidget);
      expect(find.text('Simpan Catatan Bongkar'), findsOneWidget);

      // Enter quantity and save
      final qtyInput = find.widgetWithText(TextField, 'Contoh: 250.00');
      await tester.enterText(qtyInput, '100.0');

      final saveBtn = find.text('Simpan Catatan Bongkar');
      await tester.tap(saveBtn);
      await tester.pumpAndSettle();

      // Bottom sheet closed and success snackbar shown
      expect(find.text('Catat Progress Bongkar'), findsNothing);
      expect(find.textContaining('berhasil disimpan'), findsOneWidget);
    });

    testWidgets('Renders equipment badge and remaining status recap', (
      WidgetTester tester,
    ) async {
      final repo = _MockRepoWithLogs([
        const DischargeProgressLogEntity(
          id: 'log-1',
          shippingSessionId: 'session-001',
          movementId: 'mv-001',
          reportId: 'rep-001',
          quantity: 50.0,
          eventAt: '2026-10-26T08:00:00Z',
          notes: '[Excavator 1] Memindahkan barang dari Tongkang 1',
        ),
      ]);

      await tester.pumpWidget(
        _wrap(
          const DischargeProgressLoggerWidget(
            sessionId: 'session-001',
            checkpointId: 'cp-001',
            movementId: 'mv-001',
            allocatedQuantity: 100.0,
            unit: 'UNIT',
          ),
          repo,
        ),
      );

      await tester.pumpAndSettle();

      // Check recap: 50 dipindahkan, 50 tersisa (matching Client PDF example)
      expect(find.text('Dipindahkan: 50.0 UNIT'), findsOneWidget);
      expect(find.text('Tersisa: 50.0 UNIT'), findsOneWidget);
      expect(find.text('50.0%'), findsOneWidget);

      // Check equipment badge & notes in timeline
      expect(find.text('Excavator 1'), findsOneWidget);
      expect(find.text('+50.0 UNIT'), findsOneWidget);
      expect(find.text('[Excavator 1] Memindahkan barang dari Tongkang 1'), findsOneWidget);
    });
  });
}
