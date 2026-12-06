import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gtd_mobile_app/core/theme/app_theme.dart';
import 'package:gtd_mobile_app/features/assignments/presentation/screens/movement_detail_screen.dart';
import 'package:gtd_mobile_app/features/assignments/presentation/widgets/quantity_progress_card.dart';
import 'package:gtd_mobile_app/features/reports/data/repositories/mock_report_repository.dart';
import 'package:gtd_mobile_app/features/reports/domain/entities/template_snapshot.dart';
import 'package:gtd_mobile_app/features/reports/presentation/models/mock_report_task.dart';
import 'package:gtd_mobile_app/features/reports/presentation/providers/report_providers.dart';

class _SpyCompletionReportRepository extends MockReportRepository {
  String? completedReportId;

  @override
  Future<void> requestReportCompletion({
    required String sessionId,
    required String checkpointId,
    required String movementId,
    required String reportId,
  }) async {
    completedReportId = reportId;
  }
}

void main() {
  group('MovementDetailScreen & Granular Tasks Widget Tests', () {
    testWidgets('Renders Movement Header, Multiple PICs, and Granular Tasks', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: const MovementDetailScreen(
            movementId: 'MV-001',
            movementName: 'TB. Nusantara Jaya',
            movementType: 'TONGKANG',
            sequence: 1,
            origin: 'Mother Vessel A',
            destination: 'Pelabuhan Dumai',
            quantityText: '1,250 Ton',
          ),
        ),
      );

      await tester.pumpAndSettle();

      // 1. Header Movement
      expect(find.text('TB. Nusantara Jaya'), findsWidgets);
      expect(find.textContaining('MV-001'), findsOneWidget);
      expect(find.text('Mother Vessel A'), findsWidgets);
      expect(find.text('Pelabuhan Dumai'), findsOneWidget);
      expect(find.text('1,250 Ton'), findsOneWidget);

      // 2. Multiple PIC Section
      expect(find.text('PENANGGUNG JAWAB (MULTIPLE PIC)'), findsOneWidget);
      expect(find.text('Budi Santoso'), findsWidgets);
      expect(find.text('Dokumentasi'), findsWidgets);
      expect(find.text('Andi Pratama'), findsWidgets);
      expect(find.text('Rudi Wijaya'), findsWidgets);

      // 3. Granular Task Cards
      expect(find.text('LAPORAN MOVEMENT'), findsOneWidget);
      expect(find.text('Lashing'), findsWidgets);
      expect(find.text('Quantity'), findsOneWidget);
      expect(find.text('Dokumentasi Tongkang'), findsOneWidget);
      expect(find.text('Dokumen Manifest & BA'), findsOneWidget);

      // 4. Action Buttons
      expect(find.text('Lapor'), findsWidgets);
      expect(find.text('Edit'), findsWidgets);
      expect(find.text('Lihat'), findsWidgets);
    });

    testWidgets(
      'Tapping Lapor on Lashing opens ReportTaskFormScreen and saves draft',
      (WidgetTester tester) async {
        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: const MovementDetailScreen(
              movementId: 'MV-001',
              movementName: 'TB. Nusantara Jaya',
              movementType: 'TONGKANG',
              sequence: 1,
            ),
          ),
        );

        await tester.pumpAndSettle();

        // Tap first "Lapor" button (for Lashing)
        final laporFinder = find.text('Lapor').first;
        await tester.ensureVisible(laporFinder);
        await tester.pumpAndSettle();

        await tester.tap(laporFinder);
        await tester.pumpAndSettle();

        // Verify ReportTaskFormScreen is rendered
        expect(find.text('Lapor Lashing'), findsOneWidget);
        expect(find.text('Simpan Draft'), findsOneWidget);
        expect(find.text('Simpan Laporan'), findsOneWidget);

        // Scroll to ensure visible & tap Simpan Draft
        final simpanDraftFinder = find.text('Simpan Draft');
        await tester.ensureVisible(simpanDraftFinder);
        await tester.pumpAndSettle();

        await tester.tap(simpanDraftFinder);
        await tester.pumpAndSettle();

        // Verify popped back and snackbar shown
        expect(find.text('Lapor Lashing'), findsNothing);
        expect(
          find.text('Draft laporan berhasil disimpan ke server'),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'Renders QuantityProgressCard correctly with real tonnage metrics and no mock values',
      (WidgetTester tester) async {
        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: const Scaffold(
              body: QuantityProgressCard(
                totalQuantity: 100.0,
                reportedQuantity: 50.0,
                unit: 'Ton',
                trucks: [
                  QuantityTruckProgressItem(
                    truckName: 'DT 101 Scania',
                    tonnage: 25.0,
                    isReported: true,
                  ),
                  QuantityTruckProgressItem(
                    truckName: 'DT 102 Hino',
                    tonnage: 25.0,
                    isReported: true,
                  ),
                  QuantityTruckProgressItem(
                    truckName: 'DT 103 Fuso',
                    tonnage: 25.0,
                    isReported: false,
                  ),
                ],
              ),
            ),
          ),
        );

        await tester.pumpAndSettle();

        expect(find.text('PROGRESS MUATAN (TONNAGE)'), findsOneWidget);
        expect(find.text('50%'), findsOneWidget);
        expect(find.text('50.0'), findsOneWidget);
        expect(find.text('/ 100.0 Ton'), findsOneWidget);
        expect(find.text('Tersisa 50.0 Ton'), findsOneWidget);

        // Verify real truck items are rendered
        expect(find.textContaining('DT 101 Scania'), findsOneWidget);
        expect(find.textContaining('DT 102 Hino'), findsOneWidget);
        expect(find.textContaining('DT 103 Fuso'), findsOneWidget);

        // Verify NO hardcoded mock values are present
        expect(find.textContaining('Truk 1 (B 9123 XA)'), findsNothing);
        expect(find.textContaining('Truk 2 (B 9456 KB)'), findsNothing);
        expect(find.textContaining('Truk 3 (B 9789 TC)'), findsNothing);
        expect(find.textContaining('Truk 4 (B 9911 QA)'), findsNothing);
      },
    );

    testWidgets(
      'Renders QuantityProgressCard empty state when no trucks registered',
      (WidgetTester tester) async {
        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: const Scaffold(
              body: QuantityProgressCard(
                totalQuantity: 100.0,
                reportedQuantity: 0.0,
                unit: 'Ton',
                trucks: [],
              ),
            ),
          ),
        );

        await tester.pumpAndSettle();

        expect(find.text('0%'), findsOneWidget);
        expect(
          find.text('Belum ada armada truk yang terdaftar'),
          findsOneWidget,
        );
        expect(find.textContaining('Truk 1 (B 9123 XA)'), findsNothing);
      },
    );

    testWidgets(
      'Renders thin progress bar, completion count, and safe long ID in MovementDetailScreen',
      (WidgetTester tester) async {
        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: const MovementDetailScreen(
              movementId: 'VERY-LONG-MOVEMENT-ID-PSDCC5-9999999999',
              movementName: 'Tongkang 1',
              movementType: 'TONGKANG',
              sequence: 1,
              origin: 'Mother Vessel Alpha Pacific',
              destination: 'Pelabuhan Tanjung Priok Dermaga 12',
              quantityText: '2,500 Ton',
            ),
          ),
        );

        await tester.pumpAndSettle();

        // 1. Header has primary title and secondary ID
        expect(find.text('Tongkang 1'), findsOneWidget);
        expect(
          find.textContaining('VERY-LONG-MOVEMENT-ID-PSDCC5-9999999999'),
          findsOneWidget,
        );

        // 2. Summary Card Sections (Armada Type, Route, PIC)
        expect(find.text('Armada Tongkang / LCT'), findsOneWidget);
        expect(find.text('2,500 Ton'), findsOneWidget);
        expect(find.text('RUTE'), findsOneWidget);
        expect(find.text('Mother Vessel Alpha Pacific'), findsOneWidget);
        expect(find.text('Pelabuhan Tanjung Priok Dermaga 12'), findsOneWidget);
        expect(find.text('PENANGGUNG JAWAB (MULTIPLE PIC)'), findsOneWidget);

        // 3. Section Header & Progress Bar
        expect(find.text('LAPORAN MOVEMENT'), findsOneWidget);
        expect(find.textContaining('selesai'), findsOneWidget);
        expect(find.byType(LinearProgressIndicator), findsOneWidget);

        // 4. Verify no RenderFlex overflow
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'Collapsible PIC section toggles expansion and collapse on tap',
      (WidgetTester tester) async {
        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: const MovementDetailScreen(
              movementId: 'MV-001',
              movementName: 'TB. Nusantara Jaya',
              movementType: 'TONGKANG',
              sequence: 1,
            ),
          ),
        );

        await tester.pumpAndSettle();

        // 1. Initial state: Expanded by default
        final picHeaderFinder = find.text('PENANGGUNG JAWAB (MULTIPLE PIC)');
        await tester.ensureVisible(picHeaderFinder);
        await tester.pumpAndSettle();

        expect(find.byIcon(Icons.keyboard_arrow_up_rounded), findsOneWidget);
        expect(find.text('Budi Santoso'), findsWidgets);

        // 2. Tap header to collapse
        await tester.tap(picHeaderFinder);
        await tester.pumpAndSettle();

        expect(find.byIcon(Icons.keyboard_arrow_down_rounded), findsOneWidget);

        // 3. Tap header again to re-expand
        await tester.tap(picHeaderFinder);
        await tester.pumpAndSettle();

        expect(find.byIcon(Icons.keyboard_arrow_up_rounded), findsOneWidget);
        expect(find.text('Budi Santoso'), findsWidgets);
      },
    );

    testWidgets(
      'Explicit completion button appears when all tasks are complete and calls requestReportCompletion for Lead PIC',
      (WidgetTester tester) async {
        final mockRepo = _SpyCompletionReportRepository();
        const template = TemplateSnapshot(
          templateName: 'Tongkang Template',
          actions: [
            ReportActionSnapshot(
              key: 'ciqp',
              title: 'CIQP',
            ),
          ],
        );

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              reportRepositoryProvider.overrideWithValue(mockRepo),
            ],
            child: MaterialApp(
              theme: AppTheme.lightTheme,
              home: MovementDetailScreen(
                movementId: 'MV-001',
                movementName: 'TB. Nusantara Jaya',
                movementType: 'TONGKANG',
                sequence: 1,
                sessionId: 'SES-001',
                checkpointId: 'CHK-001',
                templateSnapshot: template,
                assignedPics: const [
                  MockPicAssignment(
                    name: 'Lead PIC',
                    role: 'Koordinator',
                    phone: '08123',
                    isPrimary: true,
                    responsibilityScope: 'ALL',
                  ),
                ],
              ),
            ),
          ),
        );

        await tester.pumpAndSettle();

        // Initially not complete, button should not exist
        expect(find.text('Selesaikan Laporan Armada'), findsNothing);

        // Open CIQP form and complete it
        final laporFinder = find.text('Lapor').first;
        await tester.ensureVisible(laporFinder);
        await tester.pumpAndSettle();
        await tester.tap(laporFinder);
        await tester.pumpAndSettle();

        final simpanLaporanFinder = find.text('Simpan Laporan');
        await tester.ensureVisible(simpanLaporanFinder);
        await tester.pumpAndSettle();
        await tester.tap(simpanLaporanFinder);
        await tester.pumpAndSettle();

        // Now all tasks are complete -> explicit completion button is visible!
        final completeButton = find.text('Selesaikan Laporan Armada');
        expect(completeButton, findsOneWidget);

        await tester.ensureVisible(completeButton);
        await tester.pumpAndSettle();
        await tester.tap(completeButton);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));

        // Verified repository method was called
        expect(mockRepo.completedReportId, 'REP-CHK-001-MV-001');
        expect(
          find.text('Laporan armada berhasil diselesaikan dan dicatat ke antrean sinkronisasi.'),
          findsOneWidget,
        );
      },
    );
  });
}
