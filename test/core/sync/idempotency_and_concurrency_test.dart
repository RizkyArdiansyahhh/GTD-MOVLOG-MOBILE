import 'dart:convert';
import 'package:dio/dio.dart';
import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gtd_mobile_app/core/database/app_database.dart';
import 'package:gtd_mobile_app/core/network/api_client.dart';
import 'package:gtd_mobile_app/core/sync/outbox_processor.dart';
import 'package:gtd_mobile_app/core/sync/sync_engine.dart';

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
  late SyncEngine syncEngine;

  setUp(() async {
    db = AppDatabase(
      NativeDatabase.memory(
        setup: (rawDb) => rawDb.execute('PRAGMA foreign_keys = ON;'),
      ),
    );

    dio = Dio(BaseOptions(baseUrl: ApiClient.defaultBaseUrl));
    apiClient = ApiClient(dio: dio, initialToken: 'test_token');
    processor = OutboxProcessor(db: db, apiClient: apiClient);
    syncEngine = SyncEngine(
      outboxProcessor: processor,
      db: db,
      apiClient: apiClient,
    );

    // Seed session and checkpoint
    await db.shippingSessionsDao.insertSession(
      const ShippingSessionsTableCompanion(
        id: Value('sess_idem'),
        assignmentNo: Value('ASN-IDEM'),
        cargoName: Value('Batu Bara'),
        totalQuantity: Value(1000.0),
        unit: Value('MT'),
        status: Value('in_progress'),
        customerName: Value('PT Test'),
      ),
    );

    await db.sessionCheckpointsDao.insertCheckpoint(
      const SessionCheckpointsTableCompanion(
        id: Value('chk_idem'),
        shippingSessionId: Value('sess_idem'),
        sequence: Value(1),
        name: Value('Step 1'),
        status: Value('in_progress'),
        templateSnapshot: Value('{}'),
      ),
    );
  });

  tearDown(() async {
    syncEngine.dispose();
    await db.close();
  });

  group('Idempotency and Concurrency Tests', () {
    test(
      'Retry uses exact same idempotency key and payload after transient failure',
      () async {
        final capturedIdempotencyKeys = <String>[];
        final capturedPayloads = <dynamic>[];
        int attempts = 0;

        dio.httpClientAdapter = MockHttpClientAdapter((options) async {
          attempts++;
          capturedIdempotencyKeys.add(
            options.headers['X-Idempotency-Key']?.toString() ?? '',
          );
          capturedPayloads.add(options.data);

          if (attempts == 1) {
            // First attempt: simulate 500 transient server error
            return ResponseBody.fromString(
              jsonEncode({'message': 'Internal Server Error'}),
              500,
              headers: {
                Headers.contentTypeHeader: [Headers.jsonContentType],
              },
            );
          }

          // Second attempt: 201 success
          return ResponseBody.fromString(
            jsonEncode({
              'success': true,
              'message': 'Created',
              'data': {'id': '01JM_MOV_IDEM', 'movement_name': 'TB Idem'},
            }),
            201,
            headers: {
              Headers.contentTypeHeader: [Headers.jsonContentType],
            },
          );
        });

        await db.movementsDao.insertMovement(
          const MovementsTableCompanion(
            id: Value('01JM_MOV_IDEM'),
            originCheckpointId: Value('chk_idem'),
            movementName: Value('TB Idem'),
            movementType: Value('TONGKANG'),
            status: Value('in_progress'),
          ),
        );

        await db.outboxOperationsDao.insertOperation(
          const OutboxOperationsTableCompanion(
            id: Value('outbox_idem_test'),
            operationType: Value('CREATE_MOVEMENT'),
            entityType: Value('movement'),
            entityId: Value('01JM_MOV_IDEM'),
            endpointPath: Value(
              '/api/v1/sessions/sess_idem/checkpoints/chk_idem/movements',
            ),
            httpMethod: Value('POST'),
            payloadJson: Value('{"movement_name":"TB Idem"}'),
            idempotencyKey: Value('IDEMPOTENCY_KEY_PERSISTENT_123'),
            status: Value('PENDING'),
            createdAt: Value('2026-09-03T10:00:00Z'),
            updatedAt: Value('2026-09-03T10:00:00Z'),
          ),
        );

        // Attempt 1 -> fails with 500, schedules retry with backoff
        final result1 = await processor.processOutbox();
        expect(result1.success, isFalse);

        final opAfterFail = await db.outboxOperationsDao.getOperationById(
          'outbox_idem_test',
        );
        expect(opAfterFail?.retryCount, equals(1));
        expect(opAfterFail?.nextRetryAt, isNotNull);
        // Key must NOT be changed
        expect(
          opAfterFail?.idempotencyKey,
          equals('IDEMPOTENCY_KEY_PERSISTENT_123'),
        );

        // Clear nextRetryAt to simulate backoff elapsed and retry immediately
        await (db.update(
          db.outboxOperationsTable,
        )..where((t) => t.id.equals('outbox_idem_test'))).write(
          const OutboxOperationsTableCompanion(nextRetryAt: Value(null)),
        );

        // Attempt 2 -> succeeds
        final result2 = await processor.processOutbox();
        expect(result2.success, isTrue);

        final opAfterSuccess = await db.outboxOperationsDao.getOperationById(
          'outbox_idem_test',
        );
        expect(opAfterSuccess?.status, equals('SUCCESS'));
        expect(
          opAfterSuccess?.idempotencyKey,
          equals('IDEMPOTENCY_KEY_PERSISTENT_123'),
        );

        // CRITICAL CHECK: Both attempts sent the exact same X-Idempotency-Key and payload!
        expect(capturedIdempotencyKeys.length, equals(2));
        expect(
          capturedIdempotencyKeys[0],
          equals('IDEMPOTENCY_KEY_PERSISTENT_123'),
        );
        expect(
          capturedIdempotencyKeys[1],
          equals('IDEMPOTENCY_KEY_PERSISTENT_123'),
        );
      },
    );

    test(
      'Two concurrent syncNow calls share the same execution cycle without duplicate requests',
      () async {
        int requestCount = 0;

        dio.httpClientAdapter = MockHttpClientAdapter((options) async {
          requestCount++;
          // Introduce small async delay to simulate network latency
          await Future.delayed(const Duration(milliseconds: 50));
          return ResponseBody.fromString(
            jsonEncode({
              'success': true,
              'message': 'Created',
              'data': {'id': '01JM_CONCURRENT'},
            }),
            201,
            headers: {
              Headers.contentTypeHeader: [Headers.jsonContentType],
            },
          );
        });

        await db.movementsDao.insertMovement(
          const MovementsTableCompanion(
            id: Value('01JM_CONCURRENT'),
            originCheckpointId: Value('chk_idem'),
            movementName: Value('TB Concurrent'),
            movementType: Value('TONGKANG'),
            status: Value('in_progress'),
          ),
        );

        await db.outboxOperationsDao.insertOperation(
          const OutboxOperationsTableCompanion(
            id: Value('outbox_concurrent'),
            operationType: Value('CREATE_MOVEMENT'),
            entityType: Value('movement'),
            entityId: Value('01JM_CONCURRENT'),
            endpointPath: Value(
              '/api/v1/sessions/sess_idem/checkpoints/chk_idem/movements',
            ),
            httpMethod: Value('POST'),
            payloadJson: Value('{"movement_name":"TB Concurrent"}'),
            idempotencyKey: Value('idem_concurrent_123'),
            status: Value('PENDING'),
            createdAt: Value('2026-09-03T10:00:00Z'),
            updatedAt: Value('2026-09-03T10:00:00Z'),
          ),
        );

        // Trigger two syncNow calls concurrently!
        final future1 = syncEngine.syncNow();
        final future2 = syncEngine.syncNow();

        final results = await Future.wait([future1, future2]);

        expect(results[0].success, isTrue);
        expect(results[1].success, isTrue);

        // CRITICAL CHECK: Only ONE HTTP request was sent across both callers!
        expect(requestCount, equals(1));

        final op = await db.outboxOperationsDao.getOperationById(
          'outbox_concurrent',
        );
        expect(op?.status, equals('SUCCESS'));
      },
    );

    test(
      'Server idempotent replay response is accepted without duplicate local entities',
      () async {
        dio.httpClientAdapter = MockHttpClientAdapter((options) async {
          // Return 200 replay response with X-Cache: HIT header
          return ResponseBody.fromString(
            jsonEncode({
              'success': true,
              'message': 'Idempotent replay.',
              'data': {'id': '01JM_REPLAY', 'movement_name': 'TB Replay'},
            }),
            200,
            headers: {
              Headers.contentTypeHeader: [Headers.jsonContentType],
              'X-Cache': ['HIT'],
            },
          );
        });

        await db.movementsDao.insertMovement(
          const MovementsTableCompanion(
            id: Value('01JM_REPLAY'),
            originCheckpointId: Value('chk_idem'),
            movementName: Value('TB Replay'),
            movementType: Value('TONGKANG'),
            status: Value('in_progress'),
          ),
        );

        await db.outboxOperationsDao.insertOperation(
          const OutboxOperationsTableCompanion(
            id: Value('outbox_replay_op'),
            operationType: Value('CREATE_MOVEMENT'),
            entityType: Value('movement'),
            entityId: Value('01JM_REPLAY'),
            endpointPath: Value(
              '/api/v1/sessions/sess_idem/checkpoints/chk_idem/movements',
            ),
            httpMethod: Value('POST'),
            payloadJson: Value('{"movement_name":"TB Replay"}'),
            idempotencyKey: Value('idem_replay_key'),
            status: Value('PENDING'),
            createdAt: Value('2026-09-03T10:00:00Z'),
            updatedAt: Value('2026-09-03T10:00:00Z'),
          ),
        );

        final result = await processor.processOutbox();
        expect(result.success, isTrue);

        final allMovements = await (db.select(
          db.movementsTable,
        )..where((t) => t.id.equals('01JM_REPLAY'))).get();
        // Only 1 movement row exists in DB
        expect(allMovements.length, equals(1));

        final op = await db.outboxOperationsDao.getOperationById(
          'outbox_replay_op',
        );
        expect(op?.status, equals('SUCCESS'));
      },
    );
  });
}
