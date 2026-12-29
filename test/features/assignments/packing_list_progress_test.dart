import 'package:drift/drift.dart' as drift;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gtd_mobile_app/core/database/app_database.dart';
import 'package:gtd_mobile_app/core/theme/app_theme.dart';
import 'package:gtd_mobile_app/features/assignments/domain/entities/packing_list_progress.dart';
import 'package:gtd_mobile_app/features/assignments/presentation/widgets/add_movement_dialog.dart';
import 'package:gtd_mobile_app/features/assignments/presentation/widgets/packing_list_progress_card.dart';
import 'package:gtd_mobile_app/features/master_data/data/repositories/mock_master_data_repository.dart';
import 'package:gtd_mobile_app/features/master_data/presentation/providers/master_data_providers.dart';
import 'package:gtd_mobile_app/features/reports/data/repositories/mock_report_repository.dart';
import 'package:gtd_mobile_app/features/reports/domain/entities/packing_list_item.dart';
import 'package:gtd_mobile_app/features/reports/presentation/models/mock_report_task.dart';
import 'package:gtd_mobile_app/features/reports/presentation/providers/report_providers.dart';
import 'package:gtd_mobile_app/features/reports/presentation/screens/report_task_form_screen.dart';
import 'package:sqlite3/sqlite3.dart' as sqlite3;

void main() {
  group('B3/B5 PackingListProgressCard & Local Pending Merge', () {
    test('mergePendingDeltas combines server snapshot with unsynced local logs', () {
      final serverSnapshot = PackingListProgress.fromMap({
        'session_id': 'ses-1',
        'checkpoint_id': 'chk-1',
        'checkpoint_sequence': 1,
        'stage_label': 'Dipindah ke Tongkang',
        'cargo_type': 'BULK',
        'tolerance_percent': 0.5,
        'overall': {
          'calculation_mode': 'single_unit',
          'total_quantity': 1000,
          'done_quantity': 900,
          'remaining_quantity': 100,
          'unit': 'MT',
          'percentage': 90.0,
          'is_over_100': false,
          'is_within_tolerance': false,
          'status_badge': 'Dalam Proses',
        },
        'items': [
          {
            'id': 'item-1',
            'line_no': 1,
            'item_name': 'Batu Bara Thermal',
            'measure_type': 'BULK',
            'unit': 'MT',
            'is_active': true,
            'total_quantity': 1000,
            'done_quantity': 900,
            'remaining_quantity': 100,
            'percentage': 90.0,
            'is_over_100': false,
            'is_within_tolerance': false,
            'status_badge': 'Dalam Proses',
            'exceeds_previous_step': false,
          },
        ],
        'movements': const [],
        'warnings': const [],
      });

      final merged = serverSnapshot.mergePendingDeltas({'item-1': 96.0});
      expect(merged.items.first.doneQuantity, 996.0);
      expect(merged.items.first.remainingQuantity, 4.0);
      expect(merged.items.first.percentage, 99.6);
      expect(merged.items.first.isWithinTolerance, isTrue);
      expect(merged.items.first.statusBadge, 'Selesai (dalam toleransi)');
      expect(merged.overall.percentage, 99.6);
    });

    testWidgets(
      'PackingListProgressCard renders items, tolerance badge, >100% warning, and truck parent progress',
      (tester) async {
        final progress = PackingListProgress.fromMap({
          'session_id': 'ses-1',
          'checkpoint_id': 'chk-3',
          'checkpoint_sequence': 3,
          'stage_label': 'Dimuat ke Truk',
          'cargo_type': 'BULK',
          'tolerance_percent': 0.5,
          'overall': {
            'calculation_mode': 'single_unit',
            'total_quantity': 1000,
            'done_quantity': 996,
            'remaining_quantity': 4,
            'unit': 'MT',
            'percentage': 99.6,
            'is_over_100': false,
            'is_within_tolerance': true,
            'status_badge': 'Selesai (dalam toleransi)',
          },
          'items': [
            {
              'id': 'item-1',
              'line_no': 1,
              'item_name': 'Batu Bara Thermal',
              'measure_type': 'BULK',
              'unit': 'MT',
              'is_active': true,
              'total_quantity': 1000,
              'done_quantity': 996,
              'remaining_quantity': 4,
              'percentage': 99.6,
              'is_over_100': false,
              'is_within_tolerance': true,
              'status_badge': 'Selesai (dalam toleransi)',
              'exceeds_previous_step': false,
            },
          ],
          'movements': [
            {
              'id': 'mov-t1',
              'movement_name': 'KT 1001 AA',
              'movement_type': 'hauling',
              'status': 'in_progress',
              'parent_movement_id': 'mov-b1',
              'parent_movement_name': 'BG Prima 01',
              'allocated_quantity': null,
              'allocated_unit': 'MT',
              'reported_quantity': 30,
              'unit': 'MT',
              'progress_percent': null,
              'parent_allocated_quantity': 500,
              'parent_trucks_reported_quantity': 130,
              'parent_progress_percent': 26,
              'allocation_locked': true,
            },
          ],
          'warnings': const [],
        });

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: Scaffold(
              body: SingleChildScrollView(
                child: PackingListProgressCard(progress: progress),
              ),
            ),
          ),
        );

        expect(find.text('PROGRES PACKING LIST • TAHAP 3'), findsOneWidget);
        expect(find.text('Dimuat ke Truk'), findsOneWidget);
        expect(find.text('Batu Bara Thermal'), findsOneWidget);
        expect(find.text('Selesai (dalam toleransi)'), findsOneWidget);
        expect(find.text('KT 1001 AA'), findsOneWidget);
        expect(find.textContaining('Induk: 130/500 (26%)'), findsOneWidget);
      },
    );

    testWidgets(
      'AddMovementDialog Step 1 shows allocation summary and warns on over-remaining allocation',
      (tester) async {
        double? submittedAlloc;
        String? submittedEventId;

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              masterDataRepositoryProvider.overrideWithValue(
                MockMasterDataRepository(),
              ),
            ],
            child: MaterialApp(
              theme: AppTheme.lightTheme,
              home: Scaffold(
                body: AddMovementDialog(
                  sequence: 1,
                  defaultName: 'Tongkang 1',
                  allocationSummary: const AllocationSummary(
                    sessionId: 'ses-1',
                    cargoType: 'BULK',
                    unit: 'MT',
                    isMixedUnit: false,
                    totalPackingList: 1000,
                    allocatedQuantity: 600,
                    remainingUnallocated: 400,
                  ),
                  onSubmit: (
                    name,
                    parentId, {
                    bargeId,
                    truckId,
                    capacityTon,
                    callSign,
                    brandModel,
                    vendorName,
                    allocatedQuantity,
                    allocatedUnit,
                    clientEventId,
                  }) async {
                    submittedAlloc = allocatedQuantity;
                    submittedEventId = clientEventId;
                  },
                ),
              ),
            ),
          ),
        );

        await tester.pumpAndSettle();

        expect(find.text('Total Packing List'), findsOneWidget);
        expect(find.text('1000 MT'), findsOneWidget);
        expect(find.text('600 MT'), findsOneWidget);
        expect(find.text('400 MT'), findsOneWidget);

        // Enter allocation > remaining (500 > 400) -> first tap warns, second tap submits
        await tester.enterText(find.byType(TextField).last, '500');
        await tester.pump();

        await tester.tap(find.widgetWithText(ElevatedButton, 'Tambah Tongkang'));
        await tester.pumpAndSettle();
        expect(submittedAlloc, isNull);
        expect(
          find.textContaining('Alokasi melebihi sisa kuota belum dialokasikan'),
          findsOneWidget,
        );

        // Second tap confirms and submits
        await tester.tap(find.widgetWithText(ElevatedButton, 'Tambah Tongkang'));
        await tester.pumpAndSettle();
        expect(submittedAlloc, 500.0);
        expect(submittedEventId, isNotNull);
        expect(submittedEventId!.isNotEmpty, isTrue);
      },
    );

    test(
      'Drift schema v7 -> v8 onUpgrade creates packing_list_items & quantity_logs without losing outbox/reports',
      () async {
        final rawDb = sqlite3.sqlite3.openInMemory();

        // Simulate an existing v7 database with an outbox row and a report row
        rawDb.execute('''
          CREATE TABLE outbox_operations (
            id TEXT NOT NULL PRIMARY KEY,
            operation_type TEXT NOT NULL,
            entity_type TEXT NOT NULL,
            entity_id TEXT NOT NULL,
            endpoint_path TEXT NOT NULL,
            http_method TEXT NOT NULL,
            payload_json TEXT,
            idempotency_key TEXT NOT NULL,
            status TEXT NOT NULL,
            retry_count INTEGER NOT NULL DEFAULT 0,
            error_message TEXT,
            created_at TEXT NOT NULL,
            updated_at TEXT NOT NULL
          );
        ''');
        rawDb.execute('''
          INSERT INTO outbox_operations (
            id, operation_type, entity_type, entity_id, endpoint_path,
            http_method, payload_json, idempotency_key, status, created_at, updated_at
          ) VALUES (
            'outbox-1', 'SAVE_REPORT_DRAFT', 'report', 'rep-1', '/api/v1/test',
            'POST', '{}', 'key-1', 'PENDING', '2026-12-05T00:00:00Z', '2026-12-05T00:00:00Z'
          );
        ''');
        rawDb.execute('PRAGMA user_version = 7;');

        final appDb = AppDatabase(NativeDatabase.opened(rawDb));
        addTearDown(appDb.close);

        // Opening triggers onUpgrade(from: 7, to: 8)
        final outboxRows = await appDb.outboxOperationsDao.getPendingOperations();
        expect(outboxRows, hasLength(1));
        expect(outboxRows.single.id, 'outbox-1');

        // New tables work cleanly
        await appDb.packingListDao.upsertPackingListItems([
          const PackingListItemsTableCompanion(
            id: drift.Value('pl-1'),
            shippingSessionId: drift.Value('ses-1'),
            lineNo: drift.Value(1),
            itemName: drift.Value('Batu Bara'),
            totalQuantity: drift.Value(1000),
            unit: drift.Value('MT'),
            measureType: drift.Value('BULK'),
            isActive: drift.Value(true),
          ),
        ]);
        await appDb.packingListDao.insertQuantityLog(
          const QuantityLogsTableCompanion(
            id: drift.Value('ql-1'),
            shippingSessionId: drift.Value('ses-1'),
            sessionCheckpointId: drift.Value('chk-1'),
            packingListItemId: drift.Value('pl-1'),
            actionKey: drift.Value('bongkar_mv'),
            quantity: drift.Value(250.5),
            unit: drift.Value('MT'),
            clientEventId: drift.Value('evt-local-1'),
            reportedAt: drift.Value('2026-12-05T10:00:00Z'),
            isPendingSync: drift.Value(true),
          ),
        );

        final items = await appDb.packingListDao.getActiveItemsForSession('ses-1');
        final logs = await appDb.packingListDao.getPendingLogsForCheckpoint('ses-1', 'chk-1');
        expect(items, hasLength(1));
        expect(logs, hasLength(1));
        expect(logs.single.quantity, 250.5);
      },
    );

    testWidgets(
      'Point 5a: ReportTaskFormScreen Step 3 without packing list items hides Berat bersih & Foto Tiket Timbang',
      (tester) async {
        const task = MockReportTask(
          code: 'muat_barang',
          title: 'Muat Barang ke Truk',
          description: 'Catat jumlah barang yang dimuat ke truk',
        );

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              reportRepositoryProvider.overrideWithValue(MockReportRepository()),
              packingListItemsProvider('ses-empty').overrideWith(
                (ref) async => const <PackingListItem>[],
              ),
            ],
            child: MaterialApp(
              theme: AppTheme.lightTheme,
              home: const ReportTaskFormScreen(
                task: task,
                movementName: 'KT 9001 TEST',
                movementId: 'mov-1',
                sessionId: 'ses-empty',
                checkpointId: 'chk-3',
                sequence: 3,
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.textContaining('Berat Bersih'), findsNothing);
        expect(find.text('Foto Tiket Timbang'), findsNothing);
        expect(find.textContaining('tidak dapat diselesaikan'), findsNothing);
      },
    );

    testWidgets(
      'Point 5b: ReportTaskFormScreen Step 3 with COUNT item hides Berat bersih & Foto Tiket Timbang',
      (tester) async {
        const task = MockReportTask(
          code: 'muat_barang',
          title: 'Muat Barang ke Truk',
          description: 'Catat jumlah barang yang dimuat ke truk',
        );

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              reportRepositoryProvider.overrideWithValue(MockReportRepository()),
              packingListItemsProvider('ses-count').overrideWith(
                (ref) async => const <PackingListItem>[
                  PackingListItem(
                    id: 'item-count-1',
                    rawName: 'Excavator CAT 320',
                    quantity: 2,
                    unit: 'UNIT',
                    measureType: 'COUNT',
                    label: 'Excavator CAT 320 (2 UNIT)',
                  ),
                ],
              ),
            ],
            child: MaterialApp(
              theme: AppTheme.lightTheme,
              home: const ReportTaskFormScreen(
                task: task,
                movementName: 'KT 9001 TEST',
                movementId: 'mov-1',
                sessionId: 'ses-count',
                checkpointId: 'chk-3',
                sequence: 3,
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.textContaining('Berat Bersih'), findsNothing);
        expect(find.text('Foto Tiket Timbang'), findsNothing);
      },
    );

    testWidgets(
      'Point 5c: ReportTaskFormScreen Step 3 with BULK item shows Berat bersih & Foto Tiket Timbang',
      (tester) async {
        const task = MockReportTask(
          code: 'muat_barang',
          title: 'Muat Barang ke Truk',
          description: 'Catat jumlah barang yang dimuat ke truk',
        );

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              reportRepositoryProvider.overrideWithValue(MockReportRepository()),
              packingListItemsProvider('ses-bulk').overrideWith(
                (ref) async => const <PackingListItem>[
                  PackingListItem(
                    id: 'item-bulk-1',
                    rawName: 'Batu Bara Thermal',
                    quantity: 100,
                    unit: 'MT',
                    measureType: 'BULK',
                    label: 'Batu Bara Thermal (100 MT)',
                  ),
                ],
              ),
            ],
            child: MaterialApp(
              theme: AppTheme.lightTheme,
              home: const ReportTaskFormScreen(
                task: task,
                movementName: 'KT 9001 TEST',
                movementId: 'mov-1',
                sessionId: 'ses-bulk',
                checkpointId: 'chk-3',
                sequence: 3,
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(
          find.textContaining(RegExp(r'Berat Bersih \(MT\)', caseSensitive: false)),
          findsOneWidget,
        );
        expect(find.text('Foto Tiket Timbang'), findsOneWidget);
      },
    );
  });
}
