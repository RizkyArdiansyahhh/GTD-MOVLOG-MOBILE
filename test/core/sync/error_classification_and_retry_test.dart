import 'dart:async';
import 'dart:convert';
import 'package:dio/dio.dart';
import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gtd_mobile_app/core/database/app_database.dart';
import 'package:gtd_mobile_app/core/network/api_client.dart';
import 'package:gtd_mobile_app/core/sync/outbox_processor.dart';
import 'package:gtd_mobile_app/core/sync/sync_engine.dart';
import 'package:gtd_mobile_app/core/sync/sync_types.dart';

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
    apiClient = ApiClient(dio: dio, initialToken: 'initial_token');
    processor = OutboxProcessor(db: db, apiClient: apiClient);
    syncEngine = SyncEngine(
      outboxProcessor: processor,
      db: db,
      apiClient: apiClient,
    );

    // Seed session, checkpoint, movement, and report
    await db.shippingSessionsDao.insertSession(
      const ShippingSessionsTableCompanion(
        id: Value('sess_err'),
        assignmentNo: Value('ASN-ERR'),
        cargoName: Value('Batubara'),
        totalQuantity: Value(1000.0),
        unit: Value('MT'),
        status: Value('in_progress'),
        customerName: Value('PT Test'),
      ),
    );

    await db.sessionCheckpointsDao.insertCheckpoint(
      const SessionCheckpointsTableCompanion(
        id: Value('chk_err'),
        shippingSessionId: Value('sess_err'),
        sequence: Value(1),
        name: Value('Step 1'),
        status: Value('in_progress'),
        templateSnapshot: Value('{}'),
      ),
    );

    await db.movementsDao.insertMovement(
      const MovementsTableCompanion(
        id: Value('mov_err'),
        originCheckpointId: Value('chk_err'),
        movementName: Value('TB Error'),
        movementType: Value('TONGKANG'),
        status: Value('in_progress'),
      ),
    );

    await db.reportsDao.insertReport(
      const ReportsTableCompanion(
        id: Value('rep_err'),
        sessionCheckpointId: Value('chk_err'),
        movementId: Value('mov_err'),
        status: Value('in_progress'),
        isPendingSync: Value(true),
      ),
    );
  });

  tearDown(() async {
    syncEngine.dispose();
    await db.close();
  });

  group('Error Classification, Retry, and Stale Response Protection Tests', () {
    test(
      '401 pauses sync, keeps operation PENDING, sets authRequired, and resumes upon token restoration',
      () async {
        bool return401 = true;

        dio.httpClientAdapter = MockHttpClientAdapter((options) async {
          if (return401) {
            return ResponseBody.fromString(
              jsonEncode({
                'success': false,
                'message': 'Unauthenticated.',
                'error_code': 'UNAUTHENTICATED',
              }),
              401,
              headers: {
                Headers.contentTypeHeader: [Headers.jsonContentType],
              },
            );
          }

          return ResponseBody.fromString(
            jsonEncode({
              'success': true,
              'message': 'Report saved',
              'data': {'id': 'rep_err'},
            }),
            200,
            headers: {
              Headers.contentTypeHeader: [Headers.jsonContentType],
            },
          );
        });

        await db.outboxOperationsDao.insertOperation(
          const OutboxOperationsTableCompanion(
            id: Value('op_auth_test'),
            operationType: Value('SAVE_REPORT_DRAFT'),
            entityType: Value('report'),
            entityId: Value('rep_err'),
            endpointPath: Value(
              '/api/v1/sessions/sess_err/checkpoints/chk_err/movements/mov_err/report',
            ),
            httpMethod: Value('POST'),
            payloadJson: Value('{"fields":{"t1":"v1"}}'),
            idempotencyKey: Value('idem_auth_test'),
            status: Value('PENDING'),
            createdAt: Value('2026-09-03T10:00:00Z'),
            updatedAt: Value('2026-09-03T10:00:00Z'),
          ),
        );

        // Trigger sync
        final result1 = await syncEngine.syncNow();
        expect(result1.isAuthRequired, isTrue);
        expect(syncEngine.currentState.status, equals(SyncStatus.authRequired));

        // CRITICAL: Operation must remain PENDING (NOT deleted, NOT failed)
        final opAfter401 = await db.outboxOperationsDao.getOperationById(
          'op_auth_test',
        );
        expect(opAfter401?.status, equals('PENDING'));
        expect(
          opAfter401?.retryCount,
          equals(0),
        ); // Did not consume retry attempts

        // Now restore valid token!
        return401 = false;
        syncEngine.setAuthToken('restored_valid_sanctum_token');

        // Wait a moment for automatic resume
        await Future.delayed(const Duration(milliseconds: 50));

        // Operation should now be SUCCESS
        final opAfterToken = await db.outboxOperationsDao.getOperationById(
          'op_auth_test',
        );
        expect(opAfterToken?.status, equals('SUCCESS'));
      },
    );

    test('404 NOT_FOUND marks operation FAILED without infinite retry', () async {
      dio.httpClientAdapter = MockHttpClientAdapter((options) async {
        return ResponseBody.fromString(
          jsonEncode({
            'success': false,
            'message': 'Resource not found.',
            'error_code': 'NOT_FOUND',
          }),
          404,
          headers: {
            Headers.contentTypeHeader: [Headers.jsonContentType],
          },
        );
      });

      await db.outboxOperationsDao.insertOperation(
        const OutboxOperationsTableCompanion(
          id: Value('op_404'),
          operationType: Value('SAVE_REPORT_DRAFT'),
          entityType: Value('report'),
          entityId: Value('rep_err'),
          endpointPath: Value(
            '/api/v1/sessions/sess_err/checkpoints/chk_err/movements/mov_err/report',
          ),
          httpMethod: Value('POST'),
          idempotencyKey: Value('idem_404'),
          status: Value('PENDING'),
          createdAt: Value('2026-09-03T10:00:00Z'),
          updatedAt: Value('2026-09-03T10:00:00Z'),
        ),
      );

      final result = await processor.processOutbox();
      expect(result.success, isFalse);

      final op = await db.outboxOperationsDao.getOperationById('op_404');
      expect(op?.status, equals('FAILED'));
      expect(op?.lastErrorCode, equals('NOT_FOUND'));
    });

    test(
      '429 with valid Retry-After respects server-provided duration',
      () async {
        dio.httpClientAdapter = MockHttpClientAdapter((options) async {
          return ResponseBody.fromString(
            jsonEncode({'message': 'Too Many Requests'}),
            429,
            headers: {
              Headers.contentTypeHeader: [Headers.jsonContentType],
              'retry-after': ['45'],
            },
          );
        });

        await db.outboxOperationsDao.insertOperation(
          const OutboxOperationsTableCompanion(
            id: Value('op_retry_valid'),
            operationType: Value('SAVE_REPORT_DRAFT'),
            entityType: Value('report'),
            entityId: Value('rep_err'),
            endpointPath: Value(
              '/api/v1/sessions/sess_err/checkpoints/chk_err/movements/mov_err/report',
            ),
            httpMethod: Value('POST'),
            idempotencyKey: Value('idem_retry_valid'),
            status: Value('PENDING'),
            retryCount: Value(0),
            createdAt: Value('2026-09-03T10:00:00Z'),
            updatedAt: Value('2026-09-03T10:00:00Z'),
          ),
        );

        final beforeTime = DateTime.now().toUtc();
        final result = await processor.processOutbox();
        expect(result.success, isFalse);

        final op = await db.outboxOperationsDao.getOperationById(
          'op_retry_valid',
        );
        expect(op?.retryCount, equals(1));
        expect(op?.nextRetryAt, isNotNull);

        final scheduledTime = DateTime.parse(op!.nextRetryAt!);
        final diffSeconds = scheduledTime.difference(beforeTime).inSeconds;
        // Should be approximately 45 seconds
        expect(diffSeconds >= 43 && diffSeconds <= 47, isTrue);
      },
    );

    test(
      '429 with missing Retry-After falls back to standard exponential schedule (2s)',
      () async {
        dio.httpClientAdapter = MockHttpClientAdapter((options) async {
          return ResponseBody.fromString(
            jsonEncode({'message': 'Too Many Requests'}),
            429,
            headers: {
              Headers.contentTypeHeader: [Headers.jsonContentType],
            },
          );
        });

        await db.outboxOperationsDao.insertOperation(
          const OutboxOperationsTableCompanion(
            id: Value('op_retry_missing'),
            operationType: Value('SAVE_REPORT_DRAFT'),
            entityType: Value('report'),
            entityId: Value('rep_err'),
            endpointPath: Value(
              '/api/v1/sessions/sess_err/checkpoints/chk_err/movements/mov_err/report',
            ),
            httpMethod: Value('POST'),
            idempotencyKey: Value('idem_retry_missing'),
            status: Value('PENDING'),
            retryCount: Value(0),
            createdAt: Value('2026-09-03T10:00:00Z'),
            updatedAt: Value('2026-09-03T10:00:00Z'),
          ),
        );

        final beforeTime = DateTime.now().toUtc();
        final result = await processor.processOutbox();
        expect(result.success, isFalse);

        final op = await db.outboxOperationsDao.getOperationById(
          'op_retry_missing',
        );
        expect(op?.retryCount, equals(1));
        expect(op?.nextRetryAt, isNotNull);

        final scheduledTime = DateTime.parse(op!.nextRetryAt!);
        final diffSeconds = scheduledTime.difference(beforeTime).inSeconds;
        // Should fall back to 2 seconds
        expect(diffSeconds >= 1 && diffSeconds <= 3, isTrue);
      },
    );

    test(
      '429 with malformed Retry-After falls back to standard exponential schedule (2s)',
      () async {
        dio.httpClientAdapter = MockHttpClientAdapter((options) async {
          return ResponseBody.fromString(
            jsonEncode({'message': 'Too Many Requests'}),
            429,
            headers: {
              Headers.contentTypeHeader: [Headers.jsonContentType],
              'retry-after': ['invalid-duration-string'],
            },
          );
        });

        await db.outboxOperationsDao.insertOperation(
          const OutboxOperationsTableCompanion(
            id: Value('op_retry_malformed'),
            operationType: Value('SAVE_REPORT_DRAFT'),
            entityType: Value('report'),
            entityId: Value('rep_err'),
            endpointPath: Value(
              '/api/v1/sessions/sess_err/checkpoints/chk_err/movements/mov_err/report',
            ),
            httpMethod: Value('POST'),
            idempotencyKey: Value('idem_retry_malformed'),
            status: Value('PENDING'),
            retryCount: Value(0),
            createdAt: Value('2026-09-03T10:00:00Z'),
            updatedAt: Value('2026-09-03T10:00:00Z'),
          ),
        );

        final beforeTime = DateTime.now().toUtc();
        final result = await processor.processOutbox();
        expect(result.success, isFalse);

        final op = await db.outboxOperationsDao.getOperationById(
          'op_retry_malformed',
        );
        expect(op?.retryCount, equals(1));
        expect(op?.nextRetryAt, isNotNull);

        final scheduledTime = DateTime.parse(op!.nextRetryAt!);
        final diffSeconds = scheduledTime.difference(beforeTime).inSeconds;
        // Should fall back to 2 seconds
        expect(diffSeconds >= 1 && diffSeconds <= 3, isTrue);
      },
    );

    test(
      'Draft race: Draft A in-flight finishes, but user already saved Draft B; Draft A response does NOT clear Draft B dirty flag',
      () async {
        final draftAReceived = Completer<void>();
        final draftAComplete = Completer<void>();
        final draftBReceived = Completer<void>();
        final draftBComplete = Completer<void>();

        dio.httpClientAdapter = MockHttpClientAdapter((options) async {
          final data = options.data is String
              ? jsonDecode(options.data as String)
              : options.data;
          final isDraftA = data?['fields']?['t1'] == 'Draft A Value';

          if (isDraftA) {
            draftAReceived.complete();
            await draftAComplete.future;
            return ResponseBody.fromString(
              jsonEncode({
                'success': true,
                'message': 'Draft A saved',
                'data': {'id': 'rep_err'},
              }),
              200,
              headers: {
                Headers.contentTypeHeader: [Headers.jsonContentType],
              },
            );
          } else {
            draftBReceived.complete();
            await draftBComplete.future;
            return ResponseBody.fromString(
              jsonEncode({
                'success': true,
                'message': 'Draft B saved',
                'data': {'id': 'rep_err'},
              }),
              200,
              headers: {
                Headers.contentTypeHeader: [Headers.jsonContentType],
              },
            );
          }
        });

        // 1. Enqueue Draft A
        await db.outboxOperationsDao.insertOperation(
          const OutboxOperationsTableCompanion(
            id: Value('op_draft_a'),
            operationType: Value('SAVE_REPORT_DRAFT'),
            entityType: Value('report'),
            entityId: Value('rep_err'),
            endpointPath: Value(
              '/api/v1/sessions/sess_err/checkpoints/chk_err/movements/mov_err/report',
            ),
            httpMethod: Value('POST'),
            payloadJson: Value('{"fields":{"t1":"Draft A Value"}}'),
            idempotencyKey: Value('idem_draft_a'),
            status: Value('PENDING'),
            createdAt: Value('2026-09-03T10:00:00Z'),
            updatedAt: Value('2026-09-03T10:00:00Z'),
          ),
        );

        // Local report starts as dirty (pending sync)
        await (db.update(db.reportsTable)..where((t) => t.id.equals('rep_err')))
            .write(const ReportsTableCompanion(isPendingSync: Value(true)));

        // Start outbox processing asynchronously
        final processFuture = processor.processOutbox();

        // Wait until Draft A is actively being executed on HTTP
        await draftAReceived.future;

        // 2. While Draft A is IN_FLIGHT, user edits report and queues Draft B!
        await db.outboxOperationsDao.insertOperation(
          const OutboxOperationsTableCompanion(
            id: Value('op_draft_b'),
            operationType: Value('SAVE_REPORT_DRAFT'),
            entityType: Value('report'),
            entityId: Value('rep_err'),
            endpointPath: Value(
              '/api/v1/sessions/sess_err/checkpoints/chk_err/movements/mov_err/report',
            ),
            httpMethod: Value('POST'),
            payloadJson: Value('{"fields":{"t1":"Draft B Value Newer"}}'),
            idempotencyKey: Value('idem_draft_b'),
            status: Value('PENDING'),
            createdAt: Value('2026-09-03T10:01:00Z'),
            updatedAt: Value('2026-09-03T10:01:00Z'),
          ),
        );

        // Allow Draft A response to arrive
        draftAComplete.complete();

        // Wait until processor proceeds to Draft B
        await draftBReceived.future;

        // AT THIS EXACT INTERMEDIATE POINT:
        // Draft A response has arrived and completed, but Draft B is pending / in-flight.
        // Assert: report.isPendingSync MUST STILL BE TRUE!
        final reportDuringRace = await db.reportsDao.getReportById('rep_err');
        expect(
          reportDuringRace?.isPendingSync,
          isTrue,
          reason: 'Draft A response must not clear newer Draft B dirty state!',
        );

        final opA = await db.outboxOperationsDao.getOperationById('op_draft_a');
        expect(opA?.status, equals('SUCCESS'));

        // Now allow Draft B to complete
        draftBComplete.complete();

        final result = await processFuture;
        expect(result.success, isTrue);

        // Finally: after Draft B has completed, isPendingSync is cleared!
        final reportFinal = await db.reportsDao.getReportById('rep_err');
        expect(reportFinal?.isPendingSync, isFalse);

        final opB = await db.outboxOperationsDao.getOperationById('op_draft_b');
        expect(opB?.status, equals('SUCCESS'));
      },
    );
  });
}
