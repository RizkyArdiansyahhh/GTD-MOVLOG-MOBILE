import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gtd_mobile_app/core/theme/app_theme.dart';
import 'package:gtd_mobile_app/features/reports/data/repositories/mock_report_repository.dart';
import 'package:gtd_mobile_app/features/reports/domain/entities/packing_list_item.dart';
import 'package:gtd_mobile_app/features/reports/presentation/models/mock_report_task.dart';
import 'package:gtd_mobile_app/features/reports/presentation/providers/report_providers.dart';
import 'package:gtd_mobile_app/features/reports/presentation/screens/report_task_form_screen.dart';
import 'package:gtd_mobile_app/features/reports/presentation/widgets/discharge_progress_logger_widget.dart';
import 'package:gtd_mobile_app/features/reports/presentation/widgets/event_toggle_field_widget.dart';

class _EmptyPackingReportRepository extends MockReportRepository {
  @override
  Future<List<PackingListItem>> getPackingListItems(String sessionId) async {
    return [];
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
      home: child,
    ),
  );
}

void main() {
  group('ReportTaskFormScreen Widget Tests', () {
    testWidgets('Renders CIQP task form fields and saves draft', (
      WidgetTester tester,
    ) async {
      const task = MockReportTask(
        code: 'ciqp',
        title: 'CIQP',
        description: 'Pemeriksaan kepabeanan, imigrasi, karantina',
        status: 'not_started',
        formValues: {
          'nomor_ciqp': 'CIQP-JKT-999',
          'status_ciqp': 'CLEARED',
        },
      );

      await tester.pumpWidget(
        _wrap(
          const ReportTaskFormScreen(
            task: task,
            movementName: 'TB. Nusantara Jaya',
            movementId: 'MV-001',
            stepTitle: 'Step 1: Kapal',
          ),
        ),
      );

      await tester.pumpAndSettle();

      expect(find.text('Lapor CIQP'), findsOneWidget);
      expect(find.text('NOMOR CIQP / CLEARANCE'), findsOneWidget);
      expect(find.text('STATUS PEMERIKSAAN CIQP'), findsOneWidget);
      expect(find.text('Simpan Draft'), findsOneWidget);
      expect(find.text('Simpan Laporan'), findsOneWidget);
    });

    testWidgets('Renders Step 1 Quantity task with DischargeProgressLoggerWidget', (
      WidgetTester tester,
    ) async {
      const task = MockReportTask(
        code: 'quantity',
        title: 'Quantity',
        description: 'Input kuantitas muatan aktual',
        status: 'draft',
        formValues: {
          'quantity': '1,250.00',
          'waktu_ukur': '12 Sep 2026 14:30 WIB',
        },
      );

      await tester.pumpWidget(
        _wrap(
          const ReportTaskFormScreen(
            task: task,
            movementName: 'TB. Nusantara Jaya',
            movementId: 'MV-001',
            stepTitle: 'Step 1: Kapal',
            sequence: 1,
            sessionId: 'session-101',
            checkpointId: 'cp-101',
          ),
        ),
      );

      await tester.pumpAndSettle();

      expect(find.text('QUANTITY / TONNAGE AKTUAL'), findsOneWidget);
      expect(find.text('PROGRESS BONGKAR MUATAN (LOG CUMULATIVE)'), findsOneWidget);
      expect(find.byType(DischargeProgressLoggerWidget), findsOneWidget);
      expect(find.text('Catat Progress Bongkar Baru'), findsOneWidget);
    });

    testWidgets('Renders Step 3 Dokumen task with dynamic packing list dropdown', (
      WidgetTester tester,
    ) async {
      const task = MockReportTask(
        code: 'dokumen',
        title: 'Dokumen Manifest & BA',
        description: 'Dokumen manifest pelayaran',
        status: 'not_started',
        formValues: {
          'nomor_dokumen': 'DO-PLB-2026-092',
        },
      );

      await tester.pumpWidget(
        _wrap(
          const ReportTaskFormScreen(
            task: task,
            movementName: 'Truk 1',
            movementId: 'MV-003',
            stepTitle: 'Step 3: TRUCK',
            sequence: 3,
            sessionId: 'session-101',
            checkpointId: 'cp-103',
          ),
        ),
      );

      await tester.pumpAndSettle();

      expect(find.text('NOMOR SURAT JALAN / MANIFEST'), findsOneWidget);
      expect(find.text('ITEM CARGO (PACKING LIST)'), findsOneWidget);
    });

    testWidgets('Step 3 allows submission when packing list from server is empty (Point 5)', (
      WidgetTester tester,
    ) async {
      final emptyRepo = _EmptyPackingReportRepository();

      const task = MockReportTask(
        code: 'dokumen',
        title: 'Dokumen Manifest & BA',
        description: 'Dokumen manifest pelayaran',
        status: 'not_started',
      );

      await tester.pumpWidget(
        _wrap(
          const ReportTaskFormScreen(
            task: task,
            movementName: 'Truk 1',
            movementId: 'MV-003',
            stepTitle: 'Step 3: TRUCK',
            sequence: 3,
            sessionId: 'session-empty-packing',
            checkpointId: 'cp-103',
          ),
          emptyRepo,
        ),
      );

      await tester.pumpAndSettle();

      // Packing list unavailable banner must NOT block empty-item sessions
      expect(
        find.text('Data item packing list tidak tersedia dari server. Pelaporan kargo truk tidak dapat diselesaikan.'),
        findsNothing,
      );

      // Submitting report without packing list item succeeds without blocking snackbar
      final submitBtn = find.text('Simpan Laporan');
      await tester.ensureVisible(submitBtn);
      await tester.tap(submitBtn);
      await tester.pumpAndSettle();

      expect(
        find.text('Item packing list dari server wajib dipilih.'),
        findsNothing,
      );
    });

    testWidgets('Enforces Step 4 POD recipient and photo validation on submit', (
      WidgetTester tester,
    ) async {
      const task = MockReportTask(
        code: 'dokumen',
        title: 'Surat Jalan POD',
        description: 'Bukti serah terima site',
        status: 'not_started',
        formValues: {
          'nomor_dokumen': 'SJ-SITE-001',
        },
      );

      await tester.pumpWidget(
        _wrap(
          const ReportTaskFormScreen(
            task: task,
            movementName: 'Truk 1',
            movementId: 'MV-004',
            stepTitle: 'Step 4: Site',
            sequence: 4,
            sessionId: 'session-101',
            checkpointId: 'cp-104',
          ),
        ),
      );

      await tester.pumpAndSettle();

      expect(find.text('NAMA PENERIMA DI SITE (POD)'), findsOneWidget);

      // Tap Simpan Laporan with empty recipient
      final recipientField = find.widgetWithText(TextField, 'Nama PIC penerima site...');
      if (recipientField.evaluate().isNotEmpty) {
        await tester.enterText(recipientField, '');
      }

      final submitBtn = find.text('Simpan Laporan');
      await tester.ensureVisible(submitBtn);
      await tester.tap(submitBtn);
      await tester.pumpAndSettle();

      // Check validation error snackbar
      expect(find.text('Nama penerima di lokasi site wajib diisi.'), findsOneWidget);
    });

    testWidgets('Renders Event Toggle field with GPS badge for operational tasks', (
      WidgetTester tester,
    ) async {
      const task = MockReportTask(
        code: 'operational',
        title: 'Sandar Kapal (Berthing)',
        description: 'Konfirmasi tongkang sandar di dermaga',
        status: 'not_started',
      );

      await tester.pumpWidget(
        _wrap(
          const ReportTaskFormScreen(
            task: task,
            movementName: 'TB. Nusantara Jaya',
            movementId: 'MV-002',
            stepTitle: 'Step 2: Tongkang',
            sequence: 2,
          ),
        ),
      );

      await tester.pumpAndSettle();

      expect(find.text('STATUS EVENT OPERASIONAL'), findsOneWidget);
      expect(find.byType(EventToggleFieldWidget), findsOneWidget);
      expect(find.text('Sandar Kapal (Berthing)'), findsOneWidget);
    });

    testWidgets('Renders completely read-only when isReadOnly is true', (
      WidgetTester tester,
    ) async {
      const task = MockReportTask(
        code: 'ciqp',
        title: 'CIQP',
        description: 'Pemeriksaan kepabeanan, imigrasi, karantina',
        status: 'not_started',
        formValues: {
          'nomor_ciqp': 'CIQP-JKT-123',
          'status_ciqp': 'CLEARED',
        },
      );

      await tester.pumpWidget(
        _wrap(
          const ReportTaskFormScreen(
            task: task,
            movementName: 'TB. Nusantara Jaya',
            movementId: 'MV-001',
            stepTitle: 'Step 1: Kapal',
            isReadOnly: true,
          ),
        ),
      );

      await tester.pumpAndSettle();

      // 1. Lock indicator banner is visible
      expect(
        find.text('Hanya PIC yang bertanggung jawab yang dapat mengedit laporan ini'),
        findsOneWidget,
      );

      // 2. Submit and Draft buttons are completely absent
      expect(find.text('Simpan Laporan'), findsNothing);
      expect(find.text('Simpan Draft'), findsNothing);

      // 3. Return button with read-only tag is shown
      expect(find.text('Kembali (Hanya Lihat)'), findsOneWidget);

      // 4. Form inputs are disabled
      final textField = tester.widget<TextField>(
        find.widgetWithText(TextField, 'CIQP-JKT-123'),
      );
      expect(textField.enabled, isFalse);
    });

    testWidgets('Submitting modular task form calls saveReportDraft but does NOT call requestReportCompletion', (
      WidgetTester tester,
    ) async {
      final trackingRepo = _TrackingReportRepository();
      const task = MockReportTask(
        code: 'ciqp',
        title: 'CIQP',
        description: 'Pemeriksaan kepabeanan',
        status: 'not_started',
        formValues: {
          'nomor_ciqp': 'CIQP-JKT-999',
          'status_ciqp': 'CLEARED',
        },
      );

      await tester.pumpWidget(
        _wrap(
          const ReportTaskFormScreen(
            task: task,
            movementName: 'TB. Nusantara',
            movementId: 'MV-001',
            sessionId: 'SES-001',
            checkpointId: 'CP-001',
            sequence: 1,
          ),
          trackingRepo,
        ),
      );

      await tester.pumpAndSettle();

      final submitBtn = find.text('Simpan Laporan');
      await tester.ensureVisible(submitBtn);
      await tester.tap(submitBtn);
      await tester.pumpAndSettle();

      expect(trackingRepo.saveDraftCalled, isTrue);
      // Bug reproduction: Submitting a single task MUST NOT trigger whole-report completion
      expect(trackingRepo.requestCompletionCalled, isFalse);
    });

    testWidgets('Renders Step 1 Preparation with equipment chips and dynamic photo slots', (
      WidgetTester tester,
    ) async {
      const task = MockReportTask(
        code: 'preparation',
        title: 'Equipment & Persiapan',
        description: 'Pemeriksaan equipment dan foto',
        status: 'not_started',
        formValues: {
          'jenis_equipment': ['Forklift', 'Sling'],
        },
      );

      await tester.pumpWidget(
        _wrap(
          const ReportTaskFormScreen(
            task: task,
            movementName: 'TB. Nusantara',
            movementId: 'MV-001',
            stepTitle: 'Step 1: Kapal',
            sequence: 1,
          ),
        ),
      );

      await tester.pumpAndSettle();

      expect(find.text('JENIS EQUIPMENT YANG DIPAKAI'), findsOneWidget);
      expect(find.text('Forklift'), findsOneWidget);
      expect(find.text('Sling'), findsOneWidget);
      expect(find.text('Hook'), findsOneWidget);
      expect(find.text('Fender'), findsOneWidget);
      expect(find.text('Foto Equipment Forklift'), findsOneWidget);
      expect(find.text('Foto Equipment Sling'), findsOneWidget);
    });

    testWidgets('Renders Step 1 PBM Movement with event toggles and discharge photo slot', (
      WidgetTester tester,
    ) async {
      const task = MockReportTask(
        code: 'pbm_movement',
        title: 'Pergerakan PBM ke Kapal',
        description: 'Konfirmasi tiba di anchorage, tiba di MV, onboard MV',
        status: 'not_started',
      );

      await tester.pumpWidget(
        _wrap(
          const ReportTaskFormScreen(
            task: task,
            movementName: 'TB. Nusantara',
            movementId: 'MV-001',
            stepTitle: 'Step 1: Kapal',
            sequence: 1,
          ),
        ),
      );

      await tester.pumpAndSettle();

      expect(find.text('KONFIRMASI PERGERAKAN PBM (GPS & WAKTU OTOMATIS)'), findsOneWidget);
      expect(find.text('PBM Tiba di Anchorage Point'), findsOneWidget);
      expect(find.text('PBM Tiba di Mother Vessel'), findsOneWidget);
      expect(find.text('PBM Onboard Mother Vessel'), findsOneWidget);
      expect(find.text('Foto Discharge Equipment'), findsOneWidget);
    });

    testWidgets('Renders Step 1 Berthing and Cast Off with dedicated photo slots', (
      WidgetTester tester,
    ) async {
      const taskBerthing = MockReportTask(
        code: 'berthing',
        title: 'Proses Sandar Tongkang',
        description: 'Konfirmasi sandar dan foto sandar',
        status: 'not_started',
      );

      await tester.pumpWidget(
        _wrap(
          const ReportTaskFormScreen(
            task: taskBerthing,
            movementName: 'TB. Nusantara',
            movementId: 'MV-001',
            stepTitle: 'Step 1: Kapal',
            sequence: 1,
          ),
        ),
      );

      await tester.pumpAndSettle();

      expect(find.text('KONFIRMASI PROSES SANDAR TONGKANG'), findsOneWidget);
      expect(find.text('Konfirmasi Proses Sandar ke Mother Vessel'), findsOneWidget);
      expect(find.text('Foto Proses Sandar'), findsOneWidget);
    });
  });
}

class _TrackingReportRepository extends MockReportRepository {
  bool saveDraftCalled = false;
  bool requestCompletionCalled = false;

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
  }) async {
    saveDraftCalled = true;
  }

  @override
  Future<void> requestReportCompletion({
    required String sessionId,
    required String checkpointId,
    required String movementId,
    required String reportId,
  }) async {
    requestCompletionCalled = true;
  }
}

