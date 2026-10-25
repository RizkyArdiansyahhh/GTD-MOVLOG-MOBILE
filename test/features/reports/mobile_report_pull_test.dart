import 'dart:convert';
import 'dart:typed_data';
import 'package:dio/dio.dart';
import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gtd_mobile_app/core/database/app_database.dart';
import 'package:gtd_mobile_app/core/network/api_client.dart';
import 'package:gtd_mobile_app/features/reports/data/repositories/offline_report_repository.dart';
import 'package:gtd_mobile_app/features/reports/presentation/models/mock_report_task.dart';
import 'package:gtd_mobile_app/features/reports/presentation/providers/report_providers.dart';
import 'package:gtd_mobile_app/features/reports/presentation/screens/report_task_form_screen.dart';

class MockHttpClientAdapter implements HttpClientAdapter {
  MockHttpClientAdapter(this.handler);

  final Future<ResponseBody> Function(RequestOptions options) handler;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) {
    return handler(options);
  }

  @override
  void close({bool force = false}) {}
}

ResponseBody _jsonResponse(Map<String, dynamic> data, {int statusCode = 200}) {
  return ResponseBody.fromString(
    jsonEncode(data),
    statusCode,
    headers: {
      Headers.contentTypeHeader: [Headers.jsonContentType],
    },
  );
}

void main() {
  late AppDatabase db;
  late Dio dio;
  late ApiClient apiClient;
  late OfflineReportRepository repository;
  late Future<ResponseBody> Function(RequestOptions options) responseHandler;

  setUp(() async {
    db = AppDatabase(
      NativeDatabase.memory(
        setup: (rawDb) => rawDb.execute('PRAGMA foreign_keys = ON;'),
      ),
    );

    dio = Dio(BaseOptions(baseUrl: ApiClient.defaultBaseUrl));
    dio.httpClientAdapter = MockHttpClientAdapter((options) async {
      return responseHandler(options);
    });

    apiClient = ApiClient(dio: dio, initialToken: 'test_token');
    repository = OfflineReportRepository(db, apiClient: apiClient);

    // Seed session
    await db.shippingSessionsDao.insertSession(
      const ShippingSessionsTableCompanion(
        id: Value('sess_01'),
        assignmentNo: Value('ASN-001'),
        cargoName: Value('Batubara'),
        totalQuantity: Value(50000.0),
        unit: Value('MT'),
        status: Value('in_progress'),
        customerName: Value('PT Energi Nusantara'),
      ),
    );

    // Seed checkpoint
    await db.sessionCheckpointsDao.insertCheckpoint(
      const SessionCheckpointsTableCompanion(
        id: Value('chk_step_1'),
        shippingSessionId: Value('sess_01'),
        sequence: Value(1),
        name: Value('Step 1 STS'),
        status: Value('in_progress'),
        templateSnapshot: Value(
          '{"template_name": "STS Template", "fields": []}',
        ),
      ),
    );

    // Seed movement
    await db.movementsDao.insertMovement(
      const MovementsTableCompanion(
        id: Value('mov_01'),
        originCheckpointId: Value('chk_step_1'),
        movementName: Value('TB Nusantara'),
        movementType: Value('TONGKANG'),
        status: Value('in_progress'),
      ),
    );
  });

  tearDown(() async {
    await db.close();
  });

  group('Tahap 1: Mobile Report Pull and OCC Tests', () {
    test('1. Pull report saat online updates local SQLite and increments version', () async {
      responseHandler = (options) async {
        if (options.path.contains('/report')) {
          return _jsonResponse({
            'success': true,
            'data': {
              'id': 'REP-SERVER-001',
              'version': 2,
              'status': 'in_progress',
              'moved_quantity': 1500.0,
              'notes': 'Catatan dari server online',
              'values': {
                'nomor_ciqp': 'CIQP-ONLINE-001',
                'status_ciqp': 'CLEARED',
              },
              'photos': [],
            },
          });
        }
        return _jsonResponse({'success': false}, statusCode: 404);
      };

      // Call refreshReport online
      await repository.refreshReport(
        sessionId: 'sess_01',
        checkpointId: 'chk_step_1',
        movementId: 'mov_01',
      );

      final report = await repository.getReportByCheckpointAndMovement(
        'chk_step_1',
        'mov_01',
      );

      expect(report, isNotNull);
      expect(report!.version, equals(2));
      expect(report.notes, equals('Catatan dari server online'));
      expect(report.fieldValues['nomor_ciqp'], equals('CIQP-ONLINE-001'));
      expect(report.fieldValues['status_ciqp'], equals('CLEARED'));
      expect(report.isPendingSync, isFalse);
    });

    test('2. Membuka form saat offline retains local draft without throwing', () async {
      // Seed local draft first
      await repository.saveReportDraft(
        sessionId: 'sess_01',
        checkpointId: 'chk_step_1',
        movementId: 'mov_01',
        reportId: 'REP-LOCAL-001',
        fieldValues: {'nomor_ciqp': 'CIQP-LOCAL-OFFLINE'},
        notes: 'Catatan offline tersimpan',
      );

      // Simulate offline / socket exception
      responseHandler = (options) async {
        throw DioException(
          requestOptions: options,
          type: DioExceptionType.connectionError,
          error: 'No internet connection',
        );
      };

      // Calling refreshReport offline must not throw
      await expectLater(
        repository.refreshReport(
          sessionId: 'sess_01',
          checkpointId: 'chk_step_1',
          movementId: 'mov_01',
        ),
        completes,
      );

      // Local draft remains intact
      final local = await repository.getReportByCheckpointAndMovement(
        'chk_step_1',
        'mov_01',
      );
      expect(local, isNotNull);
      expect(local!.fieldValues['nomor_ciqp'], equals('CIQP-LOCAL-OFFLINE'));
      expect(local.notes, equals('Catatan offline tersimpan'));
    });

    test('3. Server memiliki versi lebih baru: clean local report is updated to server version', () async {
      // Local clean report at version 1
      await db.reportsDao.insertReport(
        const ReportsTableCompanion(
          id: Value('REP-001'),
          sessionCheckpointId: Value('chk_step_1'),
          movementId: Value('mov_01'),
          status: Value('in_progress'),
          version: Value(1),
          isPendingSync: Value(false),
          notes: Value('Versi 1 lama'),
        ),
      );

      // Server returns version 3
      responseHandler = (options) async {
        return _jsonResponse({
          'success': true,
          'data': {
            'id': 'REP-001',
            'version': 3,
            'status': 'in_progress',
            'notes': 'Versi 3 terbaru dari web',
            'values': {'nomor_ciqp': 'CIQP-V3'},
            'photos': [],
          },
        });
      };

      await repository.refreshReport(
        sessionId: 'sess_01',
        checkpointId: 'chk_step_1',
        movementId: 'mov_01',
      );

      final updated = await repository.getReportByCheckpointAndMovement(
        'chk_step_1',
        'mov_01',
      );
      expect(updated, isNotNull);
      expect(updated!.version, equals(3));
      expect(updated.notes, equals('Versi 3 terbaru dari web'));
      expect(updated.fieldValues['nomor_ciqp'], equals('CIQP-V3'));
    });

    test('4. Draft lokal masih pending (dirty): server data does NOT overwrite local work', () async {
      // Worker saves draft offline -> isPendingSync = true and active outbox row exists
      await repository.saveReportDraft(
        sessionId: 'sess_01',
        checkpointId: 'chk_step_1',
        movementId: 'mov_01',
        reportId: 'REP-DIRTY-001',
        fieldValues: {'nomor_ciqp': 'MY-PENDING-LOCAL-DRAFT'},
        notes: 'Pekerjaan lokal penting belum sync',
      );

      // Server has completely different values
      responseHandler = (options) async {
        return _jsonResponse({
          'success': true,
          'data': {
            'id': 'REP-DIRTY-001',
            'version': 5,
            'status': 'in_progress',
            'notes': 'Data server yang berbeda',
            'values': {'nomor_ciqp': 'SERVER-OVERWRITE-ATTEMPT'},
            'photos': [],
          },
        });
      };

      // Pull from server
      await repository.refreshReport(
        sessionId: 'sess_01',
        checkpointId: 'chk_step_1',
        movementId: 'mov_01',
      );

      // Local dirty draft MUST be preserved!
      final preserved = await repository.getReportByCheckpointAndMovement(
        'chk_step_1',
        'mov_01',
      );
      expect(preserved, isNotNull);
      expect(preserved!.isPendingSync, isTrue);
      expect(preserved.notes, equals('Pekerjaan lokal penting belum sync'));
      expect(preserved.fieldValues['nomor_ciqp'], equals('MY-PENDING-LOCAL-DRAFT'));
    });

    test('5. Pull gagal akibat jaringan (timeout/500): draft is not deleted or corrupted', () async {
      await repository.saveReportDraft(
        sessionId: 'sess_01',
        checkpointId: 'chk_step_1',
        movementId: 'mov_01',
        reportId: 'REP-SAFE-001',
        fieldValues: {'quantity': '2,500.00'},
        notes: 'Data aman',
      );

      responseHandler = (options) async {
        return _jsonResponse({'error': 'Internal Server Error'}, statusCode: 500);
      };

      await repository.refreshReport(
        sessionId: 'sess_01',
        checkpointId: 'chk_step_1',
        movementId: 'mov_01',
      );

      final safeReport = await repository.getReportByCheckpointAndMovement(
        'chk_step_1',
        'mov_01',
      );
      expect(safeReport, isNotNull);
      expect(safeReport!.fieldValues['quantity'], equals('2,500.00'));
      expect(safeReport.notes, equals('Data aman'));
    });

    test('6. OCC conflict: checkVersionConflict detects conflict and does not destroy draft', () async {
      // Simulate failed outbox operation with VERSION_CONFLICT
      await repository.saveReportDraft(
        sessionId: 'sess_01',
        checkpointId: 'chk_step_1',
        movementId: 'mov_01',
        reportId: 'REP-CONFLICT-001',
        fieldValues: {'nomor_ciqp': 'CIQP-MY-WORK'},
        notes: 'Pekerjaan saya',
      );

      // Set outbox operation to FAILED with VERSION_CONFLICT
      final op = await (db.select(db.outboxOperationsTable)..where((t) => t.entityId.equals('REP-CONFLICT-001'))).getSingle();
      await (db.update(db.outboxOperationsTable)..where((t) => t.id.equals(op.id))).write(
        const OutboxOperationsTableCompanion(
          status: Value('FAILED'),
          lastErrorCode: Value('VERSION_CONFLICT'),
          lastErrorMessage: Value('Laporan telah diperbarui di server oleh pengguna lain.'),
        ),
      );

      // Check conflict detection
      final conflictMsg = await repository.checkVersionConflict(
        checkpointId: 'chk_step_1',
        movementId: 'mov_01',
      );

      expect(conflictMsg, isNotNull);
      expect(conflictMsg, contains('Laporan telah diperbarui di server'));

      // Ensure local data remains intact
      final draft = await repository.getReportByCheckpointAndMovement(
        'chk_step_1',
        'mov_01',
      );
      expect(draft, isNotNull);
      expect(draft!.fieldValues['nomor_ciqp'], equals('CIQP-MY-WORK'));
      expect(draft.notes, equals('Pekerjaan saya'));
    });

    testWidgets('7. ReportTaskFormScreen displays OCC warning banner when conflict exists', (
      WidgetTester tester,
    ) async {
      // Prepare report with conflict in DB
      await repository.saveReportDraft(
        sessionId: 'sess_01',
        checkpointId: 'chk_step_1',
        movementId: 'mov_01',
        reportId: 'REP-UI-001',
        fieldValues: {'nomor_ciqp': 'CIQP-LOCAL-DRAFT'},
        notes: 'Catatan lokal',
      );

      final op = await (db.select(db.outboxOperationsTable)..where((t) => t.entityId.equals('REP-UI-001'))).getSingle();
      await (db.update(db.outboxOperationsTable)..where((t) => t.id.equals(op.id))).write(
        const OutboxOperationsTableCompanion(
          status: Value('FAILED'),
          lastErrorCode: Value('VERSION_CONFLICT'),
          lastErrorMessage: Value('Laporan telah diperbarui di server (OCC).'),
        ),
      );

      responseHandler = (options) async {
        return _jsonResponse({'success': true});
      };

      const task = MockReportTask(
        code: 'ciqp',
        title: 'CIQP',
        description: 'Pemeriksaan kepabeanan',
        status: 'draft',
        formValues: {'nomor_ciqp': 'CIQP-LOCAL-DRAFT'},
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            reportRepositoryProvider.overrideWithValue(repository),
          ],
          child: const MaterialApp(
            themeMode: ThemeMode.light,
            home: ReportTaskFormScreen(
              task: task,
              movementName: 'TB Nusantara',
              movementId: 'mov_01',
              sessionId: 'sess_01',
              checkpointId: 'chk_step_1',
              stepTitle: 'Step 1: Kapal',
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();

      // Verify OCC Conflict Banner is displayed
      expect(find.text('Konflik Sinkronisasi (OCC)'), findsOneWidget);
      expect(find.text('Laporan telah diperbarui di server (OCC).'), findsOneWidget);
      expect(find.text('Muat Ulang dari Server'), findsOneWidget);
      // Local draft is preserved and shown
      expect(find.text('CIQP-LOCAL-DRAFT'), findsOneWidget);
    });
  });
}
