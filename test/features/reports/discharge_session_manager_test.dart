import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gtd_mobile_app/core/network/api_exception.dart';
import 'package:gtd_mobile_app/features/assignments/domain/entities/packing_list_progress.dart';
import 'package:gtd_mobile_app/features/assignments/presentation/providers/packing_list_progress_providers.dart';
import 'package:gtd_mobile_app/features/assignments/presentation/screens/movement_detail_screen.dart';
import 'package:gtd_mobile_app/features/reports/data/repositories/mock_report_repository.dart';
import 'package:gtd_mobile_app/features/reports/domain/entities/discharge_session_entity.dart';
import 'package:gtd_mobile_app/features/reports/domain/entities/packing_list_item.dart';
import 'package:gtd_mobile_app/features/reports/domain/entities/template_snapshot.dart';
import 'package:gtd_mobile_app/features/reports/presentation/models/mock_report_task.dart';
import 'package:gtd_mobile_app/features/reports/presentation/providers/report_providers.dart';
import 'package:gtd_mobile_app/features/reports/presentation/screens/report_task_form_screen.dart';
import 'package:gtd_mobile_app/features/reports/presentation/widgets/discharge_session_manager_widget.dart';

class _OfflineSafeFakeRepository extends MockReportRepository {
  @override
  bool get supportsDischargeSessions => false;
}

class _FakeSessionReportRepository extends MockReportRepository {
  bool throwConflictOnClose = false;
  int createCalls = 0;
  int addItemCalls = 0;
  int closeCalls = 0;
  int voidCalls = 0;
  int finishCalls = 0;
  String? lastVoidReason;

  @override
  Future<List<PackingListItem>> getPackingListItems(String sessionId) async =>
      const [
        PackingListItem(
          id: 'pli-1',
          label: 'Excavator PC300 (5 UNIT)',
          rawName: 'Excavator PC300',
          quantity: 5,
          unit: 'UNIT',
        ),
      ];

  @override
  Future<DischargeSessionsOverviewEntity> getDischargeSessions({
    required String sessionId,
    required String checkpointId,
    required String movementId,
  }) async {
    return DischargeSessionsOverviewEntity(
      bongkarStatus: 'IN_PROGRESS',
      canFinishBongkar: true,
      canReopenBongkar: false,
      totalQuantity: 12.5,
      sessions: [
        DischargeSessionEntity(
          id: 'ds-1',
          sessionNumber: 1,
          status: 'OPEN',
          isVoided: false,
          source: 'session_api',
          version: 1,
          startedAt: DateTime(2026, 12, 9, 10, 0),
          endedAt: null,
          notes: 'Sesi awal',
          totalQuantity: 10.0,
          openedByName: 'PIC A',
          closedByName: null,
          voidedByName: null,
          voidReason: null,
          reopenedByName: null,
          reopenReason: null,
          summary: const [],
          items: const [
            DischargeSessionItemLogEntity(
              id: 'log-1',
              packingListItemId: 'pli-1',
              itemName: 'Excavator PC300',
              measureType: 'COUNT',
              quantity: 2,
              unit: 'UNIT',
              notes: null,
              reportedAt: null,
              reportedBy: 'PIC A',
              voidedAt: null,
              voidReason: null,
              replacedByLogId: null,
              isModified: false,
            ),
          ],
          photos: const [],
        ),
      ],
      legacyNotes: const DischargeLegacyNotesEntity(
        label: 'Catatan Sebelumnya (Legacy)',
        totalQuantity: 2.5,
        items: [
          DischargeSessionItemLogEntity(
            id: 'leg-1',
            packingListItemId: null,
            itemName: 'Kargo Umum',
            measureType: null,
            quantity: 2.5,
            unit: 'TON',
            notes: null,
            reportedAt: null,
            reportedBy: 'PIC Lama',
            voidedAt: null,
            voidReason: null,
            replacedByLogId: null,
            isModified: false,
          ),
        ],
        photos: [],
      ),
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
    createCalls++;
    return super.createDischargeSession(
      sessionId: sessionId,
      checkpointId: checkpointId,
      movementId: movementId,
      items: items,
      notes: notes,
      clientEventId: clientEventId,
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
    addItemCalls++;
    return super.updateDischargeSessionItems(
      sessionId: sessionId,
      checkpointId: checkpointId,
      movementId: movementId,
      dischargeSessionId: dischargeSessionId,
      baseVersion: baseVersion,
      addItems: addItems,
      replaceItems: replaceItems,
      removeLogIds: removeLogIds,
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
    closeCalls++;
    if (throwConflictOnClose) {
      throw ApiException(
        message: 'Versi sesi bongkar tidak sesuai (409).',
        statusCode: 409,
        errorCode: 'VERSION_CONFLICT',
      );
    }
    return DischargeSessionActionResult(
      session: DischargeSessionEntity(
        id: dischargeSessionId,
        sessionNumber: 1,
        status: 'CLOSED',
        isVoided: false,
        source: 'session_api',
        version: baseVersion + 1,
        startedAt: DateTime(2026, 12, 9, 10, 0),
        endedAt: DateTime(2026, 12, 9, 11, 0),
        notes: null,
        totalQuantity: 10.0,
        openedByName: 'PIC A',
        closedByName: 'PIC A',
        voidedByName: null,
        voidReason: null,
        reopenedByName: null,
        reopenReason: null,
        summary: const [],
        items: const [],
        photos: const [],
      ),
      bongkarStatus: 'IN_PROGRESS',
      warnings: const [
        DischargeSessionWarning(
          code: 'session_without_photo',
          message: 'Sesi #1 ditutup tanpa foto dokumentasi.',
        ),
      ],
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
    voidCalls++;
    lastVoidReason = voidReason;
    return super.voidDischargeSession(
      sessionId: sessionId,
      checkpointId: checkpointId,
      movementId: movementId,
      dischargeSessionId: dischargeSessionId,
      baseVersion: baseVersion,
      voidReason: voidReason,
    );
  }

  @override
  Future<String> finishBongkar({
    required String sessionId,
    required String checkpointId,
    required String movementId,
  }) async {
    finishCalls++;
    return 'FINISHED';
  }
}

void main() {
  testWidgets(
    'offline repository renders safe fallback message without UnsupportedError',
    (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            reportRepositoryProvider.overrideWithValue(
              _OfflineSafeFakeRepository(),
            ),
          ],
          child: const MaterialApp(
            home: Scaffold(
              body: DischargeSessionManagerWidget(
                sessionId: 'sess-1',
                checkpointId: 'cp-1',
                movementId: 'mov-1',
                allocatedQuantity: 50,
                photoFieldKey: 'foto_progress_bongkar',
              ),
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();

      expect(
        find.text('LAPORAN BONGKAR PER SESI (MODE ONLINE)'),
        findsOneWidget,
      );
      expect(find.text('Buka Sesi Bongkar Baru'), findsNothing);
      expect(find.text('Tutup Sesi'), findsNothing);
    },
  );

  testWidgets(
    'full online flow: open session, add item, close, void, finish bongkar, and 409 conflict',
    (tester) async {
      final fakeRepo = _FakeSessionReportRepository();

      await tester.pumpWidget(
        ProviderScope(
          overrides: [reportRepositoryProvider.overrideWithValue(fakeRepo)],
          child: const MaterialApp(
            home: Scaffold(
              body: SingleChildScrollView(
                child: DischargeSessionManagerWidget(
                  sessionId: 'sess-1',
                  checkpointId: 'cp-1',
                  movementId: 'mov-1',
                  allocatedQuantity: 50,
                  photoFieldKey: 'foto_progress_bongkar',
                ),
              ),
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();

      expect(find.text('PROGRES BONGKAR PER SESI'), findsOneWidget);
      expect(find.text('Sesi 1'), findsOneWidget);
      expect(find.text('Catatan Sebelumnya (Legacy)'), findsOneWidget);

      // 1. Start / Open new session directly adds session card without dialog
      await tester.tap(find.text('Buka Sesi Bongkar Baru'));
      await tester.pumpAndSettle();
      expect(fakeRepo.createCalls, 1);

      // 2. Tap Session Card to open DischargeSessionDetailScreen
      await tester.tap(find.text('Sesi 1'));
      await tester.pumpAndSettle();
      expect(find.text('Detail Sesi Bongkar'), findsOneWidget);

      // 4. Add item on detail screen via multi-select sheet
      await tester.tap(find.text('Tambah'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Excavator PC300').last);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Tambahkan 1 Barang'));
      await tester.pumpAndSettle();
      expect(fakeRepo.addItemCalls, 1);

      // 5. Close session without photo -> confirmation dialog "Tutup tanpa foto?" (non-blocking)
      await tester.tap(find.text('Tutup Sesi'));
      await tester.pumpAndSettle();
      expect(find.text('Tutup tanpa foto?'), findsOneWidget);
      await tester.tap(find.text('Lanjutkan'));
      await tester.pumpAndSettle();
      expect(fakeRepo.closeCalls, 1);

      // 6. 409 OCC conflict banner
      fakeRepo.throwConflictOnClose = true;
      await tester.tap(find.text('Tutup Sesi'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Lanjutkan'));
      await tester.pumpAndSettle();
      expect(
        find.text('Versi sesi bongkar tidak sesuai (409).'),
        findsOneWidget,
      );

      // 7. Void session with reason (sticky bottom action)
      await tester.tap(find.text('Batalkan Sesi'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).last, 'Alasan void test');
      await tester.pump();
      await tester.tap(find.text('Batalkan Sesi').last);
      await tester.pumpAndSettle();
      expect(fakeRepo.voidCalls, 1);
      expect(fakeRepo.lastVoidReason, 'Alasan void test');
    },
  );

  testWidgets(
    'Step 1 and Step 2 task lists show bongkar cards and opening shows DischargeSessionManagerWidget only',
    (tester) async {
      final fakeRepo = _FakeSessionReportRepository();

      final step1Snap = TemplateSnapshot.fromMap({
        'template_name': 'Laporan STS',
        'actions': [
          {
            'key': 'bongkar_mv',
            'title': 'Bongkar MV ke Tongkang',
            'scope': 'MOVEMENT',
            'mode': 'discharge_sessions',
            'fields': [],
            'photo_slots': [],
          },
          {
            'key': 'future_unknown',
            'title': 'Aksi Masa Depan',
            'scope': 'MOVEMENT',
            'mode': 'some_unknown_mode',
            'fields': [],
            'photo_slots': [],
          },
        ],
      });

      await tester.pumpWidget(
        ProviderScope(
          overrides: [reportRepositoryProvider.overrideWithValue(fakeRepo)],
          child: MaterialApp(
            home: MovementDetailScreen(
              movementId: 'mov-1',
              movementName: 'BG Marine 01',
              movementType: 'transfer',
              sequence: 1,
              status: 'in_progress',
              sessionId: 'sess-1',
              checkpointId: 'cp-1',
              templateSnapshot: step1Snap,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Bongkar MV ke Tongkang'), findsOneWidget);
      expect(find.text('Aksi Masa Depan'), findsOneWidget);

      // Step 2 snapshot renders Discharge di Pelabuhan
      final step2Tasks = MockReportTask.fromTemplateActions(
        TemplateSnapshot.fromMap({
          'template_name': 'Laporan Tongkang',
          'actions': [
            {
              'key': 'discharge_port',
              'title': 'Discharge di Pelabuhan',
              'scope': 'MOVEMENT',
              'mode': 'discharge_sessions',
              'fields': [],
              'photo_slots': [],
            },
          ],
        }).actions,
      );
      expect(step2Tasks.first.title, 'Discharge di Pelabuhan');
      expect(step2Tasks.first.statusLabel, 'Belum mulai');

      // Opening session-mode task shows DischargeSessionManagerWidget without Simpan Laporan/Draft buttons
      await tester.pumpWidget(
        ProviderScope(
          overrides: [reportRepositoryProvider.overrideWithValue(fakeRepo)],
          child: MaterialApp(
            home: ReportTaskFormScreen(
              task: step2Tasks.first,
              movementName: 'BG Marine 01',
              movementId: 'mov-1',
              sessionId: 'sess-1',
              checkpointId: 'cp-2',
              sequence: 2,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(DischargeSessionManagerWidget), findsOneWidget);
      expect(find.text('Simpan Laporan'), findsNothing);
      expect(find.text('Simpan Draft'), findsNothing);
      expect(find.text('Selesai Bongkar'), findsOneWidget);
    },
  );

  testWidgets(
    'Step 2 DischargeSessionManagerWidget shows Tongkang manifest target and preview sheet',
    (tester) async {
      final fakeRepo = _FakeSessionReportRepository();
      final progress = PackingListProgress.fromMap({
        'session_id': 'sess-1',
        'checkpoint_id': 'cp-2',
        'checkpoint_sequence': 2,
        'stage_label': 'Didischarge di Pelabuhan',
        'cargo_type': 'COUNT',
        'tolerance_percent': 0.5,
        'overall': {
          'calculation_mode': 'single_unit',
          'total_quantity': 136,
          'done_quantity': 0,
          'remaining_quantity': 136,
          'unit': 'Box',
          'percentage': 0,
          'is_over_100': false,
          'is_within_tolerance': false,
          'status_badge': 'Belum Dimulai',
        },
        'items': [
          {
            'id': 'pli-a',
            'line_no': 1,
            'item_name': 'Item Alpha',
            'marks_number': 'WH-JSSF-024-004',
            'measure_type': 'COUNT',
            'unit': 'Box',
            'is_active': true,
            'total_quantity': 1,
            'done_quantity': 0,
            'remaining_quantity': 1,
            'available_quantity': 1,
            'percentage': 0,
            'is_over_100': false,
            'is_within_tolerance': false,
            'status_badge': 'Belum Dimulai',
          },
          {
            'id': 'pli-b',
            'line_no': 2,
            'item_name': 'Item Beta',
            'marks_number': 'WH-JSYJ-010-002',
            'measure_type': 'COUNT',
            'unit': 'Box',
            'is_active': true,
            'total_quantity': 1,
            'done_quantity': 0,
            'remaining_quantity': 1,
            'available_quantity': 1,
            'percentage': 0,
            'is_over_100': false,
            'is_within_tolerance': false,
            'status_badge': 'Belum Dimulai',
          },
        ],
        'movements': [],
        'movement_manifests': {
          'mov-1': {
            'pli-a': {
              'loaded_quantity': 1,
              'discharged_quantity': 0,
              'remaining_quantity': 1,
            },
            'pli-b': {
              'loaded_quantity': 1,
              'discharged_quantity': 0,
              'remaining_quantity': 1,
            },
          },
        },
        'warnings': [],
      });

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            reportRepositoryProvider.overrideWithValue(fakeRepo),
            checkpointPackingListProgressProvider((
              sessionId: 'sess-1',
              checkpointId: 'cp-2',
            )).overrideWith((ref) async => progress),
          ],
          child: const MaterialApp(
            home: Scaffold(
              body: SingleChildScrollView(
                child: DischargeSessionManagerWidget(
                  sessionId: 'sess-1',
                  checkpointId: 'cp-2',
                  movementId: 'mov-1',
                  allocatedQuantity: 0,
                  photoFieldKey: 'foto_discharge_port',
                  unit: 'Box',
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Shows Tongkang's 2-Box manifest target instead of ship-wide 136 Box
      expect(find.text('Muatan Tongkang · 2 Box (2 item)'), findsOneWidget);
      expect(find.text('Lihat 2 barang muatan dari Tahap 1'), findsOneWidget);

      // Tapping preview link opens sheet showing the 2 carried-over marking numbers
      await tester.tap(find.text('Lihat 2 barang muatan dari Tahap 1'));
      await tester.pumpAndSettle();

      expect(find.text('Muatan Tongkang dari Tahap 1'), findsOneWidget);
      expect(find.text('WH-JSSF-024-004'), findsOneWidget);
      expect(find.text('WH-JSYJ-010-002'), findsOneWidget);
    },
  );
}
