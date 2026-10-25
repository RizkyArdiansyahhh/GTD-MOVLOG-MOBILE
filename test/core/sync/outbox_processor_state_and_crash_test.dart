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

    // Seed session and checkpoint
    await db.shippingSessionsDao.insertSession(
      const ShippingSessionsTableCompanion(
        id: Value('sess_01'),
        assignmentNo: Value('ASN-01'),
        cargoName: Value('Batubara'),
        totalQuantity: Value(50000.0),
        unit: Value('MT'),
        status: Value('in_progress'),
        customerName: Value('PT Test'),
      ),
    );

    await db.sessionCheckpointsDao.insertCheckpoint(
      const SessionCheckpointsTableCompanion(
        id: Value('chk_01'),
        shippingSessionId: Value('sess_01'),
        sequence: Value(1),
        name: Value('Step 1'),
        status: Value('in_progress'),
        templateSnapshot: Value('{}'),
      ),
    );
  });

  tearDown(() async {
    await db.close();
  });

  group('OutboxProcessor State & Crash Recovery Tests', () {
    test(
      'Operation transitions PENDING -> IN_FLIGHT -> SUCCESS upon 2xx response',
      () async {
        dio.httpClientAdapter = MockHttpClientAdapter((options) async {
          if (options.path.contains('/movements') && options.method == 'POST') {
            return ResponseBody.fromString(
              jsonEncode({
                'success': true,
                'message': 'Movement created',
                'data': {'id': '01JM_TEST_MOV', 'movement_name': 'TB Test'},
              }),
              201,
              headers: {
                Headers.contentTypeHeader: [Headers.jsonContentType],
              },
            );
          }
          return ResponseBody.fromString('{"error": "not found"}', 404);
        });

        // Insert Movement in DB
        await db.movementsDao.insertMovement(
          const MovementsTableCompanion(
            id: Value('01JM_TEST_MOV'),
            originCheckpointId: Value('chk_01'),
            movementName: Value('TB Test'),
            movementType: Value('TONGKANG'),
            status: Value('in_progress'),
          ),
        );

        // Insert PENDING outbox operation
        await db.outboxOperationsDao.insertOperation(
          const OutboxOperationsTableCompanion(
            id: Value('outbox_01'),
            operationType: Value('CREATE_MOVEMENT'),
            entityType: Value('movement'),
            entityId: Value('01JM_TEST_MOV'),
            endpointPath: Value(
              '/api/v1/sessions/sess_01/checkpoints/chk_01/movements',
            ),
            httpMethod: Value('POST'),
            payloadJson: Value('{"movement_name":"TB Test"}'),
            idempotencyKey: Value('idem_key_01'),
            status: Value('PENDING'),
            createdAt: Value('2026-09-03T10:00:00Z'),
            updatedAt: Value('2026-09-03T10:00:00Z'),
          ),
        );

        final result = await processor.processOutbox();

        expect(result.success, isTrue);
        expect(result.processedCount, equals(1));
        expect(result.successCount, equals(1));

        // Verify final outbox state in DB
        final op = await db.outboxOperationsDao.getOperationById('outbox_01');
        expect(op?.status, equals('SUCCESS'));

        // Verify movement sync state in DB
        final mov = await db.movementsDao.getMovementById('01JM_TEST_MOV');
        expect(mov?.isPendingSync, isFalse);
        expect(mov?.syncedAt, isNotNull);
      },
    );

    test(
      'Permanent 403 authorization failure transitions operation to FAILED without retry',
      () async {
        dio.httpClientAdapter = MockHttpClientAdapter((options) async {
          return ResponseBody.fromString(
            jsonEncode({
              'success': false,
              'message': 'Anda bukan petugas PIC yang ditugaskan.',
              'error_code': 'FORBIDDEN',
            }),
            403,
            headers: {
              Headers.contentTypeHeader: [Headers.jsonContentType],
            },
          );
        });

        await db.outboxOperationsDao.insertOperation(
          const OutboxOperationsTableCompanion(
            id: Value('outbox_forbidden'),
            operationType: Value('CREATE_MOVEMENT'),
            entityType: Value('movement'),
            entityId: Value('01JM_MOV_FORBIDDEN'),
            endpointPath: Value(
              '/api/v1/sessions/sess_01/checkpoints/chk_01/movements',
            ),
            httpMethod: Value('POST'),
            payloadJson: Value('{"movement_name":"TB Forbidden"}'),
            idempotencyKey: Value('idem_key_forbidden'),
            status: Value('PENDING'),
            createdAt: Value('2026-09-03T10:00:00Z'),
            updatedAt: Value('2026-09-03T10:00:00Z'),
          ),
        );

        final result = await processor.processOutbox();

        expect(result.success, isFalse);
        expect(result.failedCount, equals(1));

        final op = await db.outboxOperationsDao.getOperationById(
          'outbox_forbidden',
        );
        expect(op?.status, equals('FAILED'));
        expect(op?.lastErrorCode, equals('FORBIDDEN'));
        expect(op?.retryCount, equals(0)); // Did not blindly retry
      },
    );

    test(
      'Crash recovery: residual IN_FLIGHT operations left after restart are reset to PENDING preserving key and payload',
      () async {
        // Simulate app crash while an operation was in-flight
        await db.outboxOperationsDao.insertOperation(
          const OutboxOperationsTableCompanion(
            id: Value('outbox_crashed'),
            operationType: Value('CREATE_MOVEMENT'),
            entityType: Value('movement'),
            entityId: Value('01JM_CRASHED'),
            endpointPath: Value(
              '/api/v1/sessions/sess_01/checkpoints/chk_01/movements',
            ),
            httpMethod: Value('POST'),
            payloadJson: Value('{"movement_name":"TB Crashed"}'),
            idempotencyKey: Value('idem_key_crashed'),
            status: Value('IN_FLIGHT'), // Was in-flight during crash!
            retryCount: Value(2),
            createdAt: Value('2026-09-03T09:00:00Z'),
            updatedAt: Value('2026-09-03T09:05:00Z'),
          ),
        );

        // Perform crash recovery on restart
        final recoveredCount = await processor.recoverInFlightOperations();
        expect(recoveredCount, equals(1));

        final op = await db.outboxOperationsDao.getOperationById(
          'outbox_crashed',
        );
        expect(op?.status, equals('PENDING'));
        // CRITICAL: ID, payload, retryCount, and idempotencyKey MUST be strictly preserved!
        expect(op?.id, equals('outbox_crashed'));
        expect(op?.idempotencyKey, equals('idem_key_crashed'));
        expect(op?.payloadJson, equals('{"movement_name":"TB Crashed"}'));
        expect(op?.retryCount, equals(2));
      },
    );
  });
}
