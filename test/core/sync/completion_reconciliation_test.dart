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

    // Seed session, checkpoint, movement, and report
    await db.shippingSessionsDao.insertSession(
      const ShippingSessionsTableCompanion(
        id: Value('sess_comp'),
        assignmentNo: Value('ASN-COMP'),
        cargoName: Value('Batubara'),
        totalQuantity: Value(1000.0),
        unit: Value('MT'),
        status: Value('in_progress'),
        customerName: Value('PT Test'),
      ),
    );

    await db.sessionCheckpointsDao.insertCheckpoint(
      const SessionCheckpointsTableCompanion(
        id: Value('chk_comp'),
        shippingSessionId: Value('sess_comp'),
        sequence: Value(1),
        name: Value('Step 1'),
        status: Value('in_progress'),
        templateSnapshot: Value('{}'),
      ),
    );

    await db.movementsDao.insertMovement(
      const MovementsTableCompanion(
        id: Value('mov_comp'),
        originCheckpointId: Value('chk_comp'),
        movementName: Value('TB Comp'),
        movementType: Value('TONGKANG'),
        status: Value('in_progress'),
      ),
    );

    await db.reportsDao.insertReport(
      const ReportsTableCompanion(
        id: Value('rep_comp'),
        sessionCheckpointId: Value('chk_comp'),
        movementId: Value('mov_comp'),
        status: Value('in_progress'),
        isPendingCompletion: Value(true),
      ),
    );
  });

  tearDown(() async {
    await db.close();
  });

  group('Completion Reconciliation Tests', () {
    test(
      'Report completion: 2xx marks server report COMPLETED and clears is_pending_completion',
      () async {
        dio.httpClientAdapter = MockHttpClientAdapter((options) async {
          return ResponseBody.fromString(
            jsonEncode({
              'success': true,
              'message': 'Laporan diselesaikan.',
              'data': {'id': 'rep_comp', 'status': 'completed'},
            }),
            200,
            headers: {
              Headers.contentTypeHeader: [Headers.jsonContentType],
            },
          );
        });

        await db.outboxOperationsDao.insertOperation(
          const OutboxOperationsTableCompanion(
            id: Value('op_comp_2xx'),
            operationType: Value('COMPLETE_REPORT'),
            entityType: Value('report'),
            entityId: Value('rep_comp'),
            endpointPath: Value(
              '/api/v1/sessions/sess_comp/checkpoints/chk_comp/movements/mov_comp/report/complete',
            ),
            httpMethod: Value('POST'),
            idempotencyKey: Value('idem_comp_2xx'),
            status: Value('PENDING'),
            createdAt: Value('2026-09-03T10:00:00Z'),
            updatedAt: Value('2026-09-03T10:00:00Z'),
          ),
        );

        final result = await processor.processOutbox();
        expect(result.success, isTrue);

        final rep = await db.reportsDao.getReportById('rep_comp');
        expect(rep?.status, equals('completed'));
        expect(rep?.isPendingCompletion, isFalse);

        final op = await db.outboxOperationsDao.getOperationById('op_comp_2xx');
        expect(op?.status, equals('SUCCESS'));
      },
    );

    test(
      'Report completion: 422 triggers authoritative GET; if server is completed -> reconciled to SUCCESS',
      () async {
        dio.httpClientAdapter = MockHttpClientAdapter((options) async {
          if (options.method == 'POST' &&
              options.path.contains('/report/complete')) {
            // POST fails with 422 (e.g. report already completed on server from prior request)
            return ResponseBody.fromString(
              jsonEncode({
                'success': false,
                'message': 'Laporan ini sudah diselesaikan.',
                'error_code': 'BUSINESS_RULE_VIOLATION',
              }),
              422,
              headers: {
                Headers.contentTypeHeader: [Headers.jsonContentType],
              },
            );
          } else if (options.method == 'GET' &&
              options.path.contains('/report')) {
            // Authoritative GET confirms server report IS completed
            return ResponseBody.fromString(
              jsonEncode({
                'success': true,
                'message': 'Report retrieved',
                'data': {'id': 'rep_comp', 'status': 'completed'},
              }),
              200,
              headers: {
                Headers.contentTypeHeader: [Headers.jsonContentType],
              },
            );
          }
          return ResponseBody.fromString('{"error":"not found"}', 404);
        });

        await db.outboxOperationsDao.insertOperation(
          const OutboxOperationsTableCompanion(
            id: Value('op_comp_422_reconcile'),
            operationType: Value('COMPLETE_REPORT'),
            entityType: Value('report'),
            entityId: Value('rep_comp'),
            endpointPath: Value(
              '/api/v1/sessions/sess_comp/checkpoints/chk_comp/movements/mov_comp/report/complete',
            ),
            httpMethod: Value('POST'),
            idempotencyKey: Value('idem_comp_422'),
            status: Value('PENDING'),
            createdAt: Value('2026-09-03T10:00:00Z'),
            updatedAt: Value('2026-09-03T10:00:00Z'),
          ),
        );

        final result = await processor.processOutbox();
        expect(result.success, isTrue);

        // Successfully reconciled to completed!
        final rep = await db.reportsDao.getReportById('rep_comp');
        expect(rep?.status, equals('completed'));
        expect(rep?.isPendingCompletion, isFalse);

        final op = await db.outboxOperationsDao.getOperationById(
          'op_comp_422_reconcile',
        );
        expect(op?.status, equals('SUCCESS'));
      },
    );

    test(
      'Report completion: 422 triggers authoritative GET; if server is NOT completed -> marks FAILED and does not fake completion',
      () async {
        dio.httpClientAdapter = MockHttpClientAdapter((options) async {
          if (options.method == 'POST') {
            return ResponseBody.fromString(
              jsonEncode({
                'success': false,
                'message': 'Semua field wajib diisi sebelum penyelesaian.',
                'error_code': 'VALIDATION_FAILED',
              }),
              422,
              headers: {
                Headers.contentTypeHeader: [Headers.jsonContentType],
              },
            );
          } else if (options.method == 'GET') {
            // Authoritative GET confirms server report is NOT completed (still in_progress)
            return ResponseBody.fromString(
              jsonEncode({
                'success': true,
                'message': 'Report retrieved',
                'data': {'id': 'rep_comp', 'status': 'in_progress'},
              }),
              200,
              headers: {
                Headers.contentTypeHeader: [Headers.jsonContentType],
              },
            );
          }
          return ResponseBody.fromString('{"error":"not found"}', 404);
        });

        await db.outboxOperationsDao.insertOperation(
          const OutboxOperationsTableCompanion(
            id: Value('op_comp_422_fail'),
            operationType: Value('COMPLETE_REPORT'),
            entityType: Value('report'),
            entityId: Value('rep_comp'),
            endpointPath: Value(
              '/api/v1/sessions/sess_comp/checkpoints/chk_comp/movements/mov_comp/report/complete',
            ),
            httpMethod: Value('POST'),
            idempotencyKey: Value('idem_comp_422_fail'),
            status: Value('PENDING'),
            createdAt: Value('2026-09-03T10:00:00Z'),
            updatedAt: Value('2026-09-03T10:00:00Z'),
          ),
        );

        final result = await processor.processOutbox();
        expect(result.success, isFalse);

        // Local status MUST remain honest (in_progress, not faked completed!)
        final rep = await db.reportsDao.getReportById('rep_comp');
        expect(rep?.status, equals('in_progress'));

        final op = await db.outboxOperationsDao.getOperationById(
          'op_comp_422_fail',
        );
        expect(op?.status, equals('FAILED'));
      },
    );

    test(
      'Checkpoint completion: 422 triggers authoritative GET; if server is completed -> reconciled to SUCCESS',
      () async {
        await db.sessionCheckpointsDao.setPendingCompletion('chk_comp', true);

        dio.httpClientAdapter = MockHttpClientAdapter((options) async {
          if (options.method == 'POST' && options.path.contains('/complete')) {
            return ResponseBody.fromString(
              jsonEncode({
                'success': false,
                'message': 'Tahap ini sudah selesai.',
                'error_code': 'BUSINESS_RULE_VIOLATION',
              }),
              422,
              headers: {
                Headers.contentTypeHeader: [Headers.jsonContentType],
              },
            );
          } else if (options.method == 'GET') {
            return ResponseBody.fromString(
              jsonEncode({
                'success': true,
                'message': 'Checkpoint retrieved',
                'data': {'id': 'chk_comp', 'status': 'completed'},
              }),
              200,
              headers: {
                Headers.contentTypeHeader: [Headers.jsonContentType],
              },
            );
          }
          return ResponseBody.fromString('{"error":"not found"}', 404);
        });

        await db.outboxOperationsDao.insertOperation(
          const OutboxOperationsTableCompanion(
            id: Value('op_chk_422_reconcile'),
            operationType: Value('COMPLETE_CHECKPOINT'),
            entityType: Value('checkpoint'),
            entityId: Value('chk_comp'),
            endpointPath: Value(
              '/api/v1/sessions/sess_comp/checkpoints/chk_comp/complete',
            ),
            httpMethod: Value('POST'),
            idempotencyKey: Value('idem_chk_422'),
            status: Value('PENDING'),
            createdAt: Value('2026-09-03T10:00:00Z'),
            updatedAt: Value('2026-09-03T10:00:00Z'),
          ),
        );

        final result = await processor.processOutbox();
        expect(result.success, isTrue);

        final chk = await db.sessionCheckpointsDao.getCheckpointById(
          'chk_comp',
        );
        expect(chk?.status, equals('completed'));
        expect(chk?.isPendingCompletion, isFalse);

        final op = await db.outboxOperationsDao.getOperationById(
          'op_chk_422_reconcile',
        );
        expect(op?.status, equals('SUCCESS'));
      },
    );

    test(
      'Completion 422 followed by GET network failure remains PENDING with retry metadata and does not fake completion',
      () async {
        dio.httpClientAdapter = MockHttpClientAdapter((options) async {
          if (options.method == 'POST') {
            return ResponseBody.fromString(
              jsonEncode({
                'success': false,
                'message': 'Tahap ini sudah selesai.',
                'error_code': 'BUSINESS_RULE_VIOLATION',
              }),
              422,
              headers: {
                Headers.contentTypeHeader: [Headers.jsonContentType],
              },
            );
          } else if (options.method == 'GET') {
            // Simulate network timeout on GET
            throw DioException(
              requestOptions: options,
              type: DioExceptionType.connectionTimeout,
              message:
                  'Connection timed out while checking authoritative state',
            );
          }
          return ResponseBody.fromString('{"error":"not found"}', 404);
        });

        await db.outboxOperationsDao.insertOperation(
          const OutboxOperationsTableCompanion(
            id: Value('op_chk_422_net_fail'),
            operationType: Value('COMPLETE_CHECKPOINT'),
            entityType: Value('checkpoint'),
            entityId: Value('chk_comp'),
            endpointPath: Value(
              '/api/v1/sessions/sess_comp/checkpoints/chk_comp/complete',
            ),
            httpMethod: Value('POST'),
            idempotencyKey: Value('idem_chk_422_net'),
            status: Value('PENDING'),
            createdAt: Value('2026-09-03T10:00:00Z'),
            updatedAt: Value('2026-09-03T10:00:00Z'),
          ),
        );

        final result = await processor.processOutbox();
        expect(result.success, isFalse);

        // CRITICAL: Operation MUST remain PENDING with retry metadata
        final op = await db.outboxOperationsDao.getOperationById(
          'op_chk_422_net_fail',
        );
        expect(op?.status, equals('PENDING'));
        expect(op?.retryCount, equals(1));
        expect(op?.nextRetryAt, isNotNull);
        expect(op?.lastErrorCode, equals('RECONCILIATION_RETRY'));

        // Local status must remain unchanged (NOT completed)
        final chk = await db.sessionCheckpointsDao.getCheckpointById(
          'chk_comp',
        );
        expect(chk?.status, equals('in_progress'));
      },
    );
  });
}
