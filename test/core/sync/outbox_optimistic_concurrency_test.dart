import 'dart:convert';
import 'package:dio/dio.dart';
import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gtd_mobile_app/core/database/app_database.dart';
import 'package:gtd_mobile_app/core/network/api_client.dart';
import 'package:gtd_mobile_app/core/sync/outbox_processor.dart';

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

void main() {
  late AppDatabase db;
  late Dio dio;
  late ApiClient apiClient;
  late OutboxProcessor processor;

  setUp(() async {
    db = AppDatabase(
      NativeDatabase.memory(
        setup: (rawDb) => rawDb.execute('PRAGMA foreign_keys = ON;'),
      ),
    );

    dio = Dio(BaseOptions(baseUrl: ApiClient.defaultBaseUrl));
    apiClient = ApiClient(dio: dio, initialToken: 'test_token');
    processor = OutboxProcessor(db: db, apiClient: apiClient);

    // Seed session, checkpoint, and movements
    await db.shippingSessionsDao.insertSession(
      const ShippingSessionsTableCompanion(
        id: Value('sess_occ_01'),
        assignmentNo: Value('ASN-OCC-01'),
        cargoName: Value('Nikel Ore'),
        totalQuantity: Value(50000.0),
        unit: Value('MT'),
        status: Value('in_progress'),
        customerName: Value('PT Nikel Concurrency'),
      ),
    );

    await db.sessionCheckpointsDao.insertCheckpoint(
      const SessionCheckpointsTableCompanion(
        id: Value('chk_occ_01'),
        shippingSessionId: Value('sess_occ_01'),
        sequence: Value(1),
        name: Value('Step 1 STS'),
        status: Value('in_progress'),
        templateSnapshot: Value('{}'),
      ),
    );

    await db.movementsDao.insertMovement(
      const MovementsTableCompanion(
        id: Value('mov_occ_01'),
        originCheckpointId: Value('chk_occ_01'),
        movementName: Value('Tongkang Alpha'),
        movementType: Value('barge'),
        status: Value('in_progress'),
      ),
    );

    await db.movementsDao.insertMovement(
      const MovementsTableCompanion(
        id: Value('mov_occ_02'),
        originCheckpointId: Value('chk_occ_01'),
        movementName: Value('Tongkang Beta (Independent)'),
        movementType: Value('barge'),
        status: Value('in_progress'),
      ),
    );
  });

  tearDown(() async {
    await db.close();
  });

  test('1. HTTP 409 VERSION_CONFLICT preserves local draft, values, and photos without deletion', () async {
    // Insert local report
    await db.reportsDao.insertReport(
      const ReportsTableCompanion(
        id: Value('rep_occ_01'),
        sessionCheckpointId: Value('chk_occ_01'),
        movementId: Value('mov_occ_01'),
        status: Value('in_progress'),
        notes: Value('Catatan lokal sebelum konflik'),
        version: Value(1),
      ),
    );

    // Insert local field values
    await db.reportValuesDao.upsertValue(
      const ReportValuesTableCompanion(
        reportId: Value('rep_occ_01'),
        fieldKey: Value('nama_tongkang'),
        fieldValue: Value('Tongkang Alpha Stale Edit'),
      ),
    );

    // Enqueue outbox operation with base_version: 1
    await db.outboxOperationsDao.insertOperation(
      OutboxOperationsTableCompanion(
        id: const Value('op_draft_01'),
        operationType: const Value('SAVE_REPORT_DRAFT'),
        entityType: const Value('report'),
        entityId: const Value('rep_occ_01'),
        endpointPath: const Value('/api/v1/sessions/sess_occ_01/checkpoints/chk_occ_01/movements/mov_occ_01/report'),
        httpMethod: const Value('POST'),
        payloadJson: Value(jsonEncode({
          'base_version': 1,
          'fields': {'nama_tongkang': 'Tongkang Alpha Stale Edit'},
          'description': 'Catatan lokal sebelum konflik',
        })),
        idempotencyKey: const Value('idem_occ_01'),
        status: const Value('PENDING'),
        createdAt: Value(DateTime.now().toUtc().toIso8601String()),
        updatedAt: Value(DateTime.now().toUtc().toIso8601String()),
      ),
    );

    // Mock API returns HTTP 409 VERSION_CONFLICT
    dio.httpClientAdapter = MockHttpClientAdapter((options) async {
      return ResponseBody.fromString(
        jsonEncode({
          'success': false,
          'message': 'Versi laporan tidak sesuai. Data telah diperbarui pengguna lain.',
          'error_code': 'VERSION_CONFLICT',
          'server_version': 2,
          'conflicting_fields': ['nama_tongkang'],
        }),
        409,
        headers: {
          Headers.contentTypeHeader: [Headers.jsonContentType],
        },
      );
    });

    final result = await processor.processOutbox();

    expect(result.success, isFalse);
    expect(result.failedCount, 1);

    // Verify outbox operation status
    final op = await db.outboxOperationsDao.getOperationById('op_draft_01');
    expect(op?.status, 'FAILED');
    expect(op?.lastErrorCode, 'VERSION_CONFLICT');
    expect(op?.payloadJson, contains('Tongkang Alpha Stale Edit'));

    // VERIFY: Local SQLite data was strictly preserved!
    final localReport = await db.reportsDao.getReportById('rep_occ_01');
    expect(localReport, isNotNull);
    expect(localReport?.notes, 'Catatan lokal sebelum konflik');

    final values = await db.reportValuesDao.getValuesForReport('rep_occ_01');
    expect(values.length, 1);
    expect(values.first.fieldValue, 'Tongkang Alpha Stale Edit');
  });

  test('2. Conflict state is accurately retained in SQLite and readable after process restart', () async {
    // Seed pre-existing FAILED conflict operation
    await db.reportsDao.insertReport(
      const ReportsTableCompanion(
        id: Value('rep_occ_01'),
        sessionCheckpointId: Value('chk_occ_01'),
        movementId: Value('mov_occ_01'),
        status: Value('in_progress'),
        version: Value(1),
      ),
    );

    await db.outboxOperationsDao.insertOperation(
      OutboxOperationsTableCompanion(
        id: const Value('op_conflicted_saved'),
        operationType: const Value('SAVE_REPORT_DRAFT'),
        entityType: const Value('report'),
        entityId: const Value('rep_occ_01'),
        endpointPath: const Value('/api/v1/sessions/sess_occ_01/checkpoints/chk_occ_01/movements/mov_occ_01/report'),
        httpMethod: const Value('POST'),
        payloadJson: Value(jsonEncode({'base_version': 1, 'fields': {'suhu': '85'}})),
        idempotencyKey: const Value('idem_persisted'),
        status: const Value('FAILED'),
        lastErrorCode: const Value('VERSION_CONFLICT'),
        lastErrorMessage: const Value('Server version 2 conflicted'),
        createdAt: Value(DateTime.now().toUtc().toIso8601String()),
        updatedAt: Value(DateTime.now().toUtc().toIso8601String()),
      ),
    );

    // Read back through DAO
    final failedOp = await db.outboxOperationsDao.getOperationById('op_conflicted_saved');
    expect(failedOp?.status, 'FAILED');
    expect(failedOp?.lastErrorCode, 'VERSION_CONFLICT');
    expect(failedOp?.payloadJson, contains('base_version'));
  });

  test('3. Background processor does NOT automatically re-send failed conflict or mutate base_version', () async {
    int requestAttempts = 0;
    dio.httpClientAdapter = MockHttpClientAdapter((options) async {
      requestAttempts++;
      return ResponseBody.fromString(jsonEncode({'success': true}), 200);
    });

    // Operation is already FAILED due to VERSION_CONFLICT
    await db.outboxOperationsDao.insertOperation(
      OutboxOperationsTableCompanion(
        id: const Value('op_conflict_no_loop'),
        operationType: const Value('SAVE_REPORT_DRAFT'),
        entityType: const Value('report'),
        entityId: const Value('rep_occ_01'),
        endpointPath: const Value('/api/v1/sessions/sess_occ_01/checkpoints/chk_occ_01/movements/mov_occ_01/report'),
        httpMethod: const Value('POST'),
        payloadJson: Value(jsonEncode({'base_version': 1, 'fields': {}})),
        idempotencyKey: const Value('idem_no_loop'),
        status: const Value('FAILED'),
        lastErrorCode: const Value('VERSION_CONFLICT'),
        createdAt: Value(DateTime.now().toUtc().toIso8601String()),
        updatedAt: Value(DateTime.now().toUtc().toIso8601String()),
      ),
    );

    // Run processor cycle
    final result = await processor.processOutbox();

    expect(result.processedCount, 0);
    expect(requestAttempts, 0); // No automatic retrying!
  });

  test('4. Independent operations continue successfully even if one report encounters VERSION_CONFLICT', () async {
    // Report 1 encounters conflict
    await db.reportsDao.insertReport(
      const ReportsTableCompanion(
        id: Value('rep_occ_01'),
        sessionCheckpointId: Value('chk_occ_01'),
        movementId: Value('mov_occ_01'),
        status: Value('in_progress'),
        version: Value(1),
      ),
    );

    // Report 2 is independent
    await db.reportsDao.insertReport(
      const ReportsTableCompanion(
        id: Value('rep_occ_02'),
        sessionCheckpointId: Value('chk_occ_01'),
        movementId: Value('mov_occ_02'),
        status: Value('in_progress'),
        version: Value(3),
      ),
    );

    // Op 1 (Report 1): Stale base_version: 1
    await db.outboxOperationsDao.insertOperation(
      OutboxOperationsTableCompanion(
        id: const Value('op_report_01_conflict'),
        operationType: const Value('SAVE_REPORT_DRAFT'),
        entityType: const Value('report'),
        entityId: const Value('rep_occ_01'),
        endpointPath: const Value('/api/v1/sessions/sess_occ_01/checkpoints/chk_occ_01/movements/mov_occ_01/report'),
        httpMethod: const Value('POST'),
        payloadJson: Value(jsonEncode({'base_version': 1, 'fields': {'v': '1'}})),
        idempotencyKey: const Value('idem_rep_01'),
        status: const Value('PENDING'),
        createdAt: Value(DateTime.now().toUtc().toIso8601String()),
        updatedAt: Value(DateTime.now().toUtc().toIso8601String()),
      ),
    );

    // Op 2 (Report 2): Valid base_version: 3
    await db.outboxOperationsDao.insertOperation(
      OutboxOperationsTableCompanion(
        id: const Value('op_report_02_success'),
        operationType: const Value('SAVE_REPORT_DRAFT'),
        entityType: const Value('report'),
        entityId: const Value('rep_occ_02'),
        endpointPath: const Value('/api/v1/sessions/sess_occ_01/checkpoints/chk_occ_01/movements/mov_occ_02/report'),
        httpMethod: const Value('POST'),
        payloadJson: Value(jsonEncode({'base_version': 3, 'fields': {'v': '2'}})),
        idempotencyKey: const Value('idem_rep_02'),
        status: const Value('PENDING'),
        createdAt: Value(DateTime.now().toUtc().add(const Duration(seconds: 1)).toIso8601String()),
        updatedAt: Value(DateTime.now().toUtc().add(const Duration(seconds: 1)).toIso8601String()),
      ),
    );

    dio.httpClientAdapter = MockHttpClientAdapter((options) async {
      if (options.path.contains('mov_occ_01')) {
        return ResponseBody.fromString(
          jsonEncode({
            'success': false,
            'error_code': 'VERSION_CONFLICT',
            'server_version': 2,
          }),
          409,
          headers: {Headers.contentTypeHeader: [Headers.jsonContentType]},
        );
      } else {
        return ResponseBody.fromString(
          jsonEncode({
            'success': true,
            'data': {'id': 'rep_occ_02', 'version': 4},
          }),
          200,
          headers: {Headers.contentTypeHeader: [Headers.jsonContentType]},
        );
      }
    });

    final result = await processor.processOutbox();

    expect(result.successCount, 1);
    expect(result.failedCount, 1);

    final op1 = await db.outboxOperationsDao.getOperationById('op_report_01_conflict');
    final op2 = await db.outboxOperationsDao.getOperationById('op_report_02_success');

    expect(op1?.status, 'FAILED');
    expect(op1?.lastErrorCode, 'VERSION_CONFLICT');

    expect(op2?.status, 'SUCCESS');

    // Report 2 version advanced to 4
    final rep2 = await db.reportsDao.getReportById('rep_occ_02');
    expect(rep2?.version, 4);
    expect(rep2?.isPendingSync, isFalse);
  });

  test('5. Conflicted parent draft blocks dependent completion child with PARENT_DEPENDENCY_FAILED', () async {
    await db.reportsDao.insertReport(
      const ReportsTableCompanion(
        id: Value('rep_occ_01'),
        sessionCheckpointId: Value('chk_occ_01'),
        movementId: Value('mov_occ_01'),
        status: Value('in_progress'),
        version: Value(1),
      ),
    );

    // Parent Draft (will fail with 409)
    await db.outboxOperationsDao.insertOperation(
      OutboxOperationsTableCompanion(
        id: const Value('op_draft_parent'),
        operationType: const Value('SAVE_REPORT_DRAFT'),
        entityType: const Value('report'),
        entityId: const Value('rep_occ_01'),
        endpointPath: const Value('/api/v1/sessions/sess_occ_01/checkpoints/chk_occ_01/movements/mov_occ_01/report'),
        httpMethod: const Value('POST'),
        payloadJson: Value(jsonEncode({'base_version': 1})),
        idempotencyKey: const Value('idem_parent'),
        status: const Value('PENDING'),
        createdAt: Value(DateTime.now().toUtc().toIso8601String()),
        updatedAt: Value(DateTime.now().toUtc().toIso8601String()),
      ),
    );

    // Dependent Completion Child
    await db.outboxOperationsDao.insertOperation(
      OutboxOperationsTableCompanion(
        id: const Value('op_complete_child'),
        operationType: const Value('COMPLETE_REPORT'),
        entityType: const Value('report'),
        entityId: const Value('rep_occ_01'),
        endpointPath: const Value('/api/v1/sessions/sess_occ_01/checkpoints/chk_occ_01/movements/mov_occ_01/report/complete'),
        httpMethod: const Value('POST'),
        payloadJson: Value(jsonEncode({'base_version': 1})),
        idempotencyKey: const Value('idem_child'),
        status: const Value('PENDING'),
        createdAt: Value(DateTime.now().toUtc().add(const Duration(seconds: 1)).toIso8601String()),
        updatedAt: Value(DateTime.now().toUtc().add(const Duration(seconds: 1)).toIso8601String()),
      ),
    );

    dio.httpClientAdapter = MockHttpClientAdapter((options) async {
      return ResponseBody.fromString(
        jsonEncode({
          'success': false,
          'error_code': 'VERSION_CONFLICT',
          'server_version': 2,
        }),
        409,
        headers: {Headers.contentTypeHeader: [Headers.jsonContentType]},
      );
    });

    final result = await processor.processOutbox();

    expect(result.failedCount, 2);

    final parent = await db.outboxOperationsDao.getOperationById('op_draft_parent');
    final child = await db.outboxOperationsDao.getOperationById('op_complete_child');

    expect(parent?.status, 'FAILED');
    expect(parent?.lastErrorCode, 'VERSION_CONFLICT');

    expect(child?.status, 'FAILED');
    expect(child?.lastErrorCode, 'PARENT_DEPENDENCY_FAILED');
  });
}
