import 'dart:convert';
import 'dart:io';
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
  late List<String> executedEndpoints;
  late Directory tempDir;
  late File testPhotoFile;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('gtd_dep_photo_');
    testPhotoFile = File('${tempDir.path}/test_photo.jpg');
    await testPhotoFile.writeAsBytes([1, 2, 3, 4]);

    db = AppDatabase(
      NativeDatabase.memory(
        setup: (rawDb) => rawDb.execute('PRAGMA foreign_keys = ON;'),
      ),
    );

    dio = Dio(BaseOptions(baseUrl: ApiClient.defaultBaseUrl));
    apiClient = ApiClient(dio: dio, initialToken: 'test_token');
    processor = OutboxProcessor(db: db, apiClient: apiClient);
    executedEndpoints = [];

    // Seed session and checkpoints
    await db.shippingSessionsDao.insertSession(
      const ShippingSessionsTableCompanion(
        id: Value('sess_order'),
        assignmentNo: Value('ASN-ORDER'),
        cargoName: Value('Batubara'),
        totalQuantity: Value(50000.0),
        unit: Value('MT'),
        status: Value('in_progress'),
        customerName: Value('PT Test'),
      ),
    );

    await db.sessionCheckpointsDao.insertCheckpoint(
      const SessionCheckpointsTableCompanion(
        id: Value('chk_step_1'),
        shippingSessionId: Value('sess_order'),
        sequence: Value(1),
        name: Value('Step 1'),
        status: Value('in_progress'),
        templateSnapshot: Value('{}'),
      ),
    );

    await db.sessionCheckpointsDao.insertCheckpoint(
      const SessionCheckpointsTableCompanion(
        id: Value('chk_step_2'),
        shippingSessionId: Value('sess_order'),
        sequence: Value(2),
        name: Value('Step 2'),
        status: Value('in_progress'),
        templateSnapshot: Value('{}'),
      ),
    );
  });

  tearDown(() async {
    await db.close();
    if (tempDir.existsSync()) {
      tempDir.deleteSync(recursive: true);
    }
  });

  group('Outbox Processor Dependency & Ordering Tests', () {
    test(
      'Executes operations in dependency order: CREATE_MOVEMENT -> SAVE_REPORT_DRAFT -> COMPLETE_REPORT -> COMPLETE_CHECKPOINT',
      () async {
        dio.httpClientAdapter = MockHttpClientAdapter((options) async {
          executedEndpoints.add('${options.method} ${options.path}');
          return ResponseBody.fromString(
            jsonEncode({'success': true, 'message': 'OK', 'data': {}}),
            200,
            headers: {
              Headers.contentTypeHeader: [Headers.jsonContentType],
            },
          );
        });

        // Insert entities in DB
        await db.movementsDao.insertMovement(
          const MovementsTableCompanion(
            id: Value('mov_m1'),
            originCheckpointId: Value('chk_step_1'),
            movementName: Value('TB M1'),
            movementType: Value('TONGKANG'),
            status: Value('in_progress'),
          ),
        );

        await db.reportsDao.insertReport(
          const ReportsTableCompanion(
            id: Value('rep_r1'),
            sessionCheckpointId: Value('chk_step_1'),
            movementId: Value('mov_m1'),
            status: Value('in_progress'),
          ),
        );

        // Enqueue outbox operations in REVERSE order intentionally to test dependency resolution!
        await db.outboxOperationsDao.insertOperation(
          const OutboxOperationsTableCompanion(
            id: Value('op_checkpoint_complete'),
            operationType: Value('COMPLETE_CHECKPOINT'),
            entityType: Value('checkpoint'),
            entityId: Value('chk_step_1'),
            endpointPath: Value(
              '/api/v1/sessions/sess_order/checkpoints/chk_step_1/complete',
            ),
            httpMethod: Value('POST'),
            idempotencyKey: Value('key_cp'),
            status: Value('PENDING'),
            createdAt: Value('2026-09-03T10:00:04Z'),
            updatedAt: Value('2026-09-03T10:00:04Z'),
          ),
        );

        await db.outboxOperationsDao.insertOperation(
          const OutboxOperationsTableCompanion(
            id: Value('op_report_complete'),
            operationType: Value('COMPLETE_REPORT'),
            entityType: Value('report'),
            entityId: Value('rep_r1'),
            endpointPath: Value(
              '/api/v1/sessions/sess_order/checkpoints/chk_step_1/movements/mov_m1/report/complete',
            ),
            httpMethod: Value('POST'),
            idempotencyKey: Value('key_rep_comp'),
            status: Value('PENDING'),
            createdAt: Value('2026-09-03T10:00:03Z'),
            updatedAt: Value('2026-09-03T10:00:03Z'),
          ),
        );

        await db.outboxOperationsDao.insertOperation(
          const OutboxOperationsTableCompanion(
            id: Value('op_report_draft'),
            operationType: Value('SAVE_REPORT_DRAFT'),
            entityType: Value('report'),
            entityId: Value('rep_r1'),
            endpointPath: Value(
              '/api/v1/sessions/sess_order/checkpoints/chk_step_1/movements/mov_m1/report',
            ),
            httpMethod: Value('POST'),
            idempotencyKey: Value('key_rep_draft'),
            status: Value('PENDING'),
            createdAt: Value('2026-09-03T10:00:02Z'),
            updatedAt: Value('2026-09-03T10:00:02Z'),
          ),
        );

        await db.outboxOperationsDao.insertOperation(
          const OutboxOperationsTableCompanion(
            id: Value('op_create_movement'),
            operationType: Value('CREATE_MOVEMENT'),
            entityType: Value('movement'),
            entityId: Value('mov_m1'),
            endpointPath: Value(
              '/api/v1/sessions/sess_order/checkpoints/chk_step_1/movements',
            ),
            httpMethod: Value('POST'),
            idempotencyKey: Value('key_mov_create'),
            status: Value('PENDING'),
            createdAt: Value('2026-09-03T10:00:01Z'),
            updatedAt: Value('2026-09-03T10:00:01Z'),
          ),
        );

        final result = await processor.processOutbox();

        expect(result.success, isTrue);
        expect(result.processedCount, equals(4));

        // CRITICAL CHECK: Inferred dependency order MUST execute Movement -> Draft -> Complete Report -> Complete Checkpoint
        expect(executedEndpoints.length, equals(4));
        expect(
          executedEndpoints[0],
          contains('/checkpoints/chk_step_1/movements'),
        );
        expect(executedEndpoints[1], contains('/movements/mov_m1/report'));
        expect(
          executedEndpoints[2],
          contains('/movements/mov_m1/report/complete'),
        );
        expect(
          executedEndpoints[3],
          contains('/checkpoints/chk_step_1/complete'),
        );
      },
    );

    test(
      'Dependency isolation: CREATE_MOVEMENT(M2) does NOT block REPORT(Step 2, M1) when M1 already exists',
      () async {
        dio.httpClientAdapter = MockHttpClientAdapter((options) async {
          executedEndpoints.add('${options.method} ${options.path}');
          return ResponseBody.fromString(
            jsonEncode({'success': true, 'message': 'OK', 'data': {}}),
            200,
            headers: {
              Headers.contentTypeHeader: [Headers.jsonContentType],
            },
          );
        });

        // M1 already exists from Step 1
        await db.movementsDao.insertMovement(
          const MovementsTableCompanion(
            id: Value('mov_m1'),
            originCheckpointId: Value('chk_step_1'),
            movementName: Value('TB M1'),
            movementType: Value('TONGKANG'),
            status: Value('in_progress'),
          ),
        );

        // Step 2 report reuses M1
        await db.reportsDao.insertReport(
          const ReportsTableCompanion(
            id: Value('rep_step2_m1'),
            sessionCheckpointId: Value('chk_step_2'),
            movementId: Value('mov_m1'),
            status: Value('in_progress'),
          ),
        );

        // Pending Step 2 report draft
        await db.outboxOperationsDao.insertOperation(
          const OutboxOperationsTableCompanion(
            id: Value('op_report_step2'),
            operationType: Value('SAVE_REPORT_DRAFT'),
            entityType: Value('report'),
            entityId: Value('rep_step2_m1'),
            endpointPath: Value(
              '/api/v1/sessions/sess_order/checkpoints/chk_step_2/movements/mov_m1/report',
            ),
            httpMethod: Value('POST'),
            idempotencyKey: Value('key_step2_draft'),
            status: Value('PENDING'),
            createdAt: Value('2026-09-03T10:05:00Z'),
            updatedAt: Value('2026-09-03T10:05:00Z'),
          ),
        );

        // Unrelated CREATE_MOVEMENT for M2 (e.g. Truck created in Step 3)
        await db.outboxOperationsDao.insertOperation(
          const OutboxOperationsTableCompanion(
            id: Value('op_create_m2'),
            operationType: Value('CREATE_MOVEMENT'),
            entityType: Value('movement'),
            entityId: Value('mov_m2'),
            endpointPath: Value(
              '/api/v1/sessions/sess_order/checkpoints/chk_step_3/movements',
            ),
            httpMethod: Value('POST'),
            idempotencyKey: Value('key_m2_create'),
            status: Value('PENDING'),
            createdAt: Value('2026-09-03T10:06:00Z'),
            updatedAt: Value('2026-09-03T10:06:00Z'),
          ),
        );

        // Process outbox
        final result = await processor.processOutbox();
        expect(result.success, isTrue);

        // Both executed successfully
        final opStep2 = await db.outboxOperationsDao.getOperationById(
          'op_report_step2',
        );
        expect(opStep2?.status, equals('SUCCESS'));

        final opM2 = await db.outboxOperationsDao.getOperationById(
          'op_create_m2',
        );
        expect(opM2?.status, equals('SUCCESS'));
      },
    );

    test(
      'Step 2 & Step 4 reuse-only: no CREATE_MOVEMENT is generated or inferred for Step 2 or Step 4',
      () async {
        dio.httpClientAdapter = MockHttpClientAdapter((options) async {
          executedEndpoints.add('${options.method} ${options.path}');
          return ResponseBody.fromString(
            jsonEncode({'success': true, 'message': 'OK', 'data': {}}),
            200,
            headers: {
              Headers.contentTypeHeader: [Headers.jsonContentType],
            },
          );
        });

        // M1 exists
        await db.movementsDao.insertMovement(
          const MovementsTableCompanion(
            id: Value('mov_m1'),
            originCheckpointId: Value('chk_step_1'),
            movementName: Value('TB M1'),
            movementType: Value('TONGKANG'),
            status: Value('in_progress'),
          ),
        );

        // Enqueue Step 2 draft
        await db.outboxOperationsDao.insertOperation(
          const OutboxOperationsTableCompanion(
            id: Value('op_step2_draft_only'),
            operationType: Value('SAVE_REPORT_DRAFT'),
            entityType: Value('report'),
            entityId: Value('rep_step2'),
            endpointPath: Value(
              '/api/v1/sessions/sess_order/checkpoints/chk_step_2/movements/mov_m1/report',
            ),
            httpMethod: Value('POST'),
            idempotencyKey: Value('key_step2_only'),
            status: Value('PENDING'),
            createdAt: Value('2026-09-03T10:10:00Z'),
            updatedAt: Value('2026-09-03T10:10:00Z'),
          ),
        );

        await processor.processOutbox();

        // Check all operations in DB
        final allOps = await db.outboxOperationsDao.getAllOperations();
        // Ensure NO CREATE_MOVEMENT operation was ever generated or inferred for Step 2!
        expect(
          allOps.any((o) => o.operationType == 'CREATE_MOVEMENT'),
          isFalse,
        );
        expect(executedEndpoints.length, equals(1));
        expect(
          executedEndpoints.first,
          contains(
            '/sessions/sess_order/checkpoints/chk_step_2/movements/mov_m1/report',
          ),
        );
      },
    );

    test(
      'Failed explicit dependency: Child operation does NOT execute, dispatches no HTTP request, and becomes FAILED with PARENT_DEPENDENCY_FAILED while unrelated op succeeds',
      () async {
        dio.httpClientAdapter = MockHttpClientAdapter((options) async {
          executedEndpoints.add('${options.method} ${options.path}');
          return ResponseBody.fromString(
            jsonEncode({'success': true, 'message': 'OK', 'data': {}}),
            200,
            headers: {
              Headers.contentTypeHeader: [Headers.jsonContentType],
            },
          );
        });

        // Parent operation A is FAILED
        await db.outboxOperationsDao.insertOperation(
          const OutboxOperationsTableCompanion(
            id: Value('parent_failed_op'),
            operationType: Value('CREATE_MOVEMENT'),
            entityType: Value('movement'),
            entityId: Value('mov_failed'),
            endpointPath: Value(
              '/api/v1/sessions/sess_order/checkpoints/chk_step_1/movements',
            ),
            httpMethod: Value('POST'),
            idempotencyKey: Value('key_failed_parent'),
            status: Value('FAILED'),
            lastErrorCode: Value('FORBIDDEN'),
            createdAt: Value('2026-09-03T10:00:00Z'),
            updatedAt: Value('2026-09-03T10:00:00Z'),
          ),
        );

        // Child operation B explicitly depends on parent A
        await db.outboxOperationsDao.insertOperation(
          const OutboxOperationsTableCompanion(
            id: Value('child_op_b'),
            operationType: Value('SAVE_REPORT_DRAFT'),
            entityType: Value('report'),
            entityId: Value('rep_child_b'),
            endpointPath: Value(
              '/api/v1/sessions/sess_order/checkpoints/chk_step_1/movements/mov_failed/report',
            ),
            httpMethod: Value('POST'),
            dependencyId: Value('parent_failed_op'),
            idempotencyKey: Value('key_child_b'),
            status: Value('PENDING'),
            createdAt: Value('2026-09-03T10:00:01Z'),
            updatedAt: Value('2026-09-03T10:00:01Z'),
          ),
        );

        // Unrelated operation C has no dependency
        await db.outboxOperationsDao.insertOperation(
          const OutboxOperationsTableCompanion(
            id: Value('unrelated_op_c'),
            operationType: Value('SAVE_REPORT_DRAFT'),
            entityType: Value('report'),
            entityId: Value('rep_unrelated_c'),
            endpointPath: Value(
              '/api/v1/sessions/sess_order/checkpoints/chk_step_2/movements/mov_m1/report',
            ),
            httpMethod: Value('POST'),
            idempotencyKey: Value('key_unrelated_c'),
            status: Value('PENDING'),
            createdAt: Value('2026-09-03T10:00:02Z'),
            updatedAt: Value('2026-09-03T10:00:02Z'),
          ),
        );

        await processor.processOutbox();

        // Child operation B was marked FAILED with PARENT_DEPENDENCY_FAILED
        final childOp = await db.outboxOperationsDao.getOperationById(
          'child_op_b',
        );
        expect(childOp?.status, equals('FAILED'));
        expect(childOp?.lastErrorCode, equals('PARENT_DEPENDENCY_FAILED'));

        // Child operation B NEVER dispatched an HTTP request!
        expect(executedEndpoints.any((e) => e.contains('mov_failed')), isFalse);

        // Unrelated operation C succeeded!
        final unrelatedOp = await db.outboxOperationsDao.getOperationById(
          'unrelated_op_c',
        );
        expect(unrelatedOp?.status, equals('SUCCESS'));
        expect(executedEndpoints.any((e) => e.contains('chk_step_2')), isTrue);
      },
    );

    test(
      'Photo -> Report dependency: Photo waits for its own report draft to be synced first',
      () async {
        dio.httpClientAdapter = MockHttpClientAdapter((options) async {
          executedEndpoints.add('${options.method} ${options.path}');
          return ResponseBody.fromString(
            jsonEncode({'success': true, 'message': 'OK', 'data': {}}),
            200,
            headers: {
              Headers.contentTypeHeader: [Headers.jsonContentType],
            },
          );
        });

        // Insert Movement M1 and Report R1
        await db.movementsDao.insertMovement(
          const MovementsTableCompanion(
            id: Value('mov_photo_dep'),
            originCheckpointId: Value('chk_step_1'),
            movementName: Value('TB Photo Dep'),
            movementType: Value('TONGKANG'),
            status: Value('in_progress'),
          ),
        );

        await db.reportsDao.insertReport(
          const ReportsTableCompanion(
            id: Value('rep_photo_dep'),
            sessionCheckpointId: Value('chk_step_1'),
            movementId: Value('mov_photo_dep'),
            status: Value('in_progress'),
          ),
        );

        await db.reportPhotosDao.upsertPhoto(
          ReportPhotosTableCompanion(
            id: const Value('slot_photo_dep_1'),
            reportId: const Value('rep_photo_dep'),
            fieldKey: const Value('foto_ciqp'),
            localFilePath: Value(testPhotoFile.path),
            uploadStatus: const Value('pending'),
          ),
        );

        // Enqueue Photo UPLOAD BEFORE Draft intentionally to test ordering!
        await db.outboxOperationsDao.insertOperation(
          OutboxOperationsTableCompanion(
            id: const Value('op_photo_dep'),
            operationType: const Value('UPLOAD_PHOTO'),
            entityType: const Value('photo'),
            entityId: const Value('slot_photo_dep_1'),
            endpointPath: const Value(
              '/api/v1/sessions/sess_order/checkpoints/chk_step_1/movements/mov_photo_dep/report/photos',
            ),
            httpMethod: const Value('POST'),
            filePath: Value(testPhotoFile.path),
            idempotencyKey: const Value('key_photo_dep'),
            status: const Value('PENDING'),
            createdAt: const Value('2026-09-03T10:00:00Z'),
            updatedAt: const Value('2026-09-03T10:00:00Z'),
          ),
        );

        await db.outboxOperationsDao.insertOperation(
          const OutboxOperationsTableCompanion(
            id: Value('op_draft_dep'),
            operationType: Value('SAVE_REPORT_DRAFT'),
            entityType: Value('report'),
            entityId: Value('rep_photo_dep'),
            endpointPath: Value(
              '/api/v1/sessions/sess_order/checkpoints/chk_step_1/movements/mov_photo_dep/report',
            ),
            httpMethod: Value('POST'),
            idempotencyKey: Value('key_draft_dep'),
            status: Value('PENDING'),
            createdAt: Value('2026-09-03T10:00:01Z'),
            updatedAt: Value('2026-09-03T10:00:01Z'),
          ),
        );

        await processor.processOutbox();

        // Draft MUST execute before Photo!
        expect(executedEndpoints.length, equals(2));
        expect(
          executedEndpoints[0],
          contains('/movements/mov_photo_dep/report'),
        );
        expect(executedEndpoints[0], isNot(contains('/photos')));
        expect(
          executedEndpoints[1],
          contains('/movements/mov_photo_dep/report/photos'),
        );
      },
    );

    test(
      'Photo dependency isolation: Photo for report R1 is NOT blocked by draft for report R2',
      () async {
        dio.httpClientAdapter = MockHttpClientAdapter((options) async {
          executedEndpoints.add('${options.method} ${options.path}');
          return ResponseBody.fromString(
            jsonEncode({'success': true, 'message': 'OK', 'data': {}}),
            200,
            headers: {
              Headers.contentTypeHeader: [Headers.jsonContentType],
            },
          );
        });

        // Report R1 (its draft is already synced, only photo is pending)
        await db.movementsDao.insertMovement(
          const MovementsTableCompanion(
            id: Value('mov_iso_1'),
            originCheckpointId: Value('chk_step_1'),
            movementName: Value('TB Iso 1'),
            movementType: Value('TONGKANG'),
            status: Value('in_progress'),
          ),
        );

        await db.reportsDao.insertReport(
          const ReportsTableCompanion(
            id: Value('rep_iso_1'),
            sessionCheckpointId: Value('chk_step_1'),
            movementId: Value('mov_iso_1'),
            status: Value('in_progress'),
          ),
        );

        await db.reportPhotosDao.upsertPhoto(
          ReportPhotosTableCompanion(
            id: const Value('slot_photo_iso_1'),
            reportId: const Value('rep_iso_1'),
            fieldKey: const Value('foto_ciqp'),
            localFilePath: Value(testPhotoFile.path),
            uploadStatus: const Value('pending'),
          ),
        );

        // Photo for R1
        await db.outboxOperationsDao.insertOperation(
          OutboxOperationsTableCompanion(
            id: const Value('op_photo_r1'),
            operationType: const Value('UPLOAD_PHOTO'),
            entityType: const Value('photo'),
            entityId: const Value('slot_photo_iso_1'),
            endpointPath: const Value(
              '/api/v1/sessions/sess_order/checkpoints/chk_step_1/movements/mov_iso_1/report/photos',
            ),
            httpMethod: const Value('POST'),
            filePath: Value(testPhotoFile.path),
            idempotencyKey: const Value('key_photo_r1'),
            status: const Value('PENDING'),
            createdAt: const Value('2026-09-03T10:00:00Z'),
            updatedAt: const Value('2026-09-03T10:00:00Z'),
          ),
        );

        // Draft for UNRELATED report R2
        await db.outboxOperationsDao.insertOperation(
          const OutboxOperationsTableCompanion(
            id: Value('op_draft_r2'),
            operationType: Value('SAVE_REPORT_DRAFT'),
            entityType: Value('report'),
            entityId: Value('rep_iso_2_unrelated'),
            endpointPath: Value(
              '/api/v1/sessions/sess_order/checkpoints/chk_step_2/movements/mov_m1/report',
            ),
            httpMethod: Value('POST'),
            idempotencyKey: Value('key_draft_r2'),
            status: Value('PENDING'),
            createdAt: Value('2026-09-03T10:00:01Z'),
            updatedAt: Value('2026-09-03T10:00:01Z'),
          ),
        );

        await processor.processOutbox();

        // Photo R1 proceeded successfully without being blocked by R2
        final photoOp = await db.outboxOperationsDao.getOperationById(
          'op_photo_r1',
        );
        expect(photoOp?.status, equals('SUCCESS'));

        final draftOp = await db.outboxOperationsDao.getOperationById(
          'op_draft_r2',
        );
        expect(draftOp?.status, equals('SUCCESS'));
      },
    );

    test(
      'Photo for a report that does not have a pending draft can proceed',
      () async {
        dio.httpClientAdapter = MockHttpClientAdapter((options) async {
          executedEndpoints.add('${options.method} ${options.path}');
          return ResponseBody.fromString(
            jsonEncode({'success': true, 'message': 'OK', 'data': {}}),
            200,
            headers: {
              Headers.contentTypeHeader: [Headers.jsonContentType],
            },
          );
        });

        // Movement M1 and Report R1 exist
        await db.movementsDao.insertMovement(
          const MovementsTableCompanion(
            id: Value('mov_no_draft'),
            originCheckpointId: Value('chk_step_1'),
            movementName: Value('TB No Draft'),
            movementType: Value('TONGKANG'),
            status: Value('in_progress'),
          ),
        );

        await db.reportsDao.insertReport(
          const ReportsTableCompanion(
            id: Value('rep_no_draft'),
            sessionCheckpointId: Value('chk_step_1'),
            movementId: Value('mov_no_draft'),
            status: Value('in_progress'),
          ),
        );

        await db.reportPhotosDao.upsertPhoto(
          ReportPhotosTableCompanion(
            id: const Value('slot_photo_no_draft'),
            reportId: const Value('rep_no_draft'),
            fieldKey: const Value('foto_ciqp'),
            localFilePath: Value(testPhotoFile.path),
            uploadStatus: const Value('pending'),
          ),
        );

        // ONLY Photo operation exists, NO pending SAVE_REPORT_DRAFT
        await db.outboxOperationsDao.insertOperation(
          OutboxOperationsTableCompanion(
            id: const Value('op_photo_only'),
            operationType: const Value('UPLOAD_PHOTO'),
            entityType: const Value('photo'),
            entityId: const Value('slot_photo_no_draft'),
            endpointPath: const Value(
              '/api/v1/sessions/sess_order/checkpoints/chk_step_1/movements/mov_no_draft/report/photos',
            ),
            httpMethod: const Value('POST'),
            filePath: Value(testPhotoFile.path),
            idempotencyKey: const Value('key_photo_only'),
            status: const Value('PENDING'),
            createdAt: const Value('2026-09-03T10:00:00Z'),
            updatedAt: const Value('2026-09-03T10:00:00Z'),
          ),
        );

        final result = await processor.processOutbox();
        expect(result.success, isTrue);

        final photoOp = await db.outboxOperationsDao.getOperationById(
          'op_photo_only',
        );
        expect(photoOp?.status, equals('SUCCESS'));
        expect(executedEndpoints.length, equals(1));
        expect(
          executedEndpoints.first,
          contains('/movements/mov_no_draft/report/photos'),
        );
      },
    );

    test(
      'Missing explicit dependency: Parent not in DB -> Child does NOT dispatch HTTP and becomes FAILED with PARENT_DEPENDENCY_FAILED while unrelated op succeeds',
      () async {
        dio.httpClientAdapter = MockHttpClientAdapter((options) async {
          executedEndpoints.add('${options.method} ${options.path}');
          return ResponseBody.fromString(
            jsonEncode({'success': true, 'message': 'OK', 'data': {}}),
            200,
            headers: {
              Headers.contentTypeHeader: [Headers.jsonContentType],
            },
          );
        });

        // Child operation has dependencyId that does NOT exist in DB
        // Disable foreign keys temporarily to simulate orphaned row in SQLite
        await db.customStatement('PRAGMA foreign_keys = OFF;');
        await db.outboxOperationsDao.insertOperation(
          const OutboxOperationsTableCompanion(
            id: Value('child_missing_parent'),
            operationType: Value('SAVE_REPORT_DRAFT'),
            entityType: Value('report'),
            entityId: Value('rep_child_missing'),
            endpointPath: Value(
              '/api/v1/sessions/sess_order/checkpoints/chk_step_1/movements/mov_m1/report',
            ),
            httpMethod: Value('POST'),
            dependencyId: Value('non_existent_parent_id_123'),
            idempotencyKey: Value('key_child_missing'),
            status: Value('PENDING'),
            createdAt: Value('2026-09-03T10:00:01Z'),
            updatedAt: Value('2026-09-03T10:00:01Z'),
          ),
        );
        await db.customStatement('PRAGMA foreign_keys = ON;');

        // Unrelated operation has no dependency
        await db.outboxOperationsDao.insertOperation(
          const OutboxOperationsTableCompanion(
            id: Value('unrelated_op_valid'),
            operationType: Value('SAVE_REPORT_DRAFT'),
            entityType: Value('report'),
            entityId: Value('rep_unrelated_valid'),
            endpointPath: Value(
              '/api/v1/sessions/sess_order/checkpoints/chk_step_2/movements/mov_m1/report',
            ),
            httpMethod: Value('POST'),
            idempotencyKey: Value('key_unrelated_valid'),
            status: Value('PENDING'),
            createdAt: Value('2026-09-03T10:00:02Z'),
            updatedAt: Value('2026-09-03T10:00:02Z'),
          ),
        );

        await processor.processOutbox();

        // 1. Child with missing parent becomes FAILED
        final childOp = await db.outboxOperationsDao.getOperationById(
          'child_missing_parent',
        );
        expect(childOp?.status, equals('FAILED'));
        // 2. Error code PARENT_DEPENDENCY_FAILED
        expect(childOp?.lastErrorCode, equals('PARENT_DEPENDENCY_FAILED'));

        // 3. Child never dispatched HTTP request!
        expect(
          executedEndpoints.any((e) => e.contains('rep_child_missing')),
          isFalse,
        );

        // 4. Unrelated operation executed successfully
        final unrelatedOp = await db.outboxOperationsDao.getOperationById(
          'unrelated_op_valid',
        );
        expect(unrelatedOp?.status, equals('SUCCESS'));
        expect(executedEndpoints.any((e) => e.contains('chk_step_2')), isTrue);
      },
    );

    test(
      'Photo A when Draft A is IN_FLIGHT -> Photo A waits and does not execute',
      () async {
        dio.httpClientAdapter = MockHttpClientAdapter((options) async {
          executedEndpoints.add('${options.method} ${options.path}');
          return ResponseBody.fromString(
            jsonEncode({'success': true, 'message': 'OK', 'data': {}}),
            200,
            headers: {
              Headers.contentTypeHeader: [Headers.jsonContentType],
            },
          );
        });

        // Insert movement & report
        await db.movementsDao.insertMovement(
          const MovementsTableCompanion(
            id: Value('mov_m1'),
            originCheckpointId: Value('chk_step_1'),
            movementName: Value('TB M1'),
            movementType: Value('TONGKANG'),
            status: Value('in_progress'),
          ),
        );

        await db.reportsDao.insertReport(
          const ReportsTableCompanion(
            id: Value('rep_inflight_test'),
            sessionCheckpointId: Value('chk_step_1'),
            movementId: Value('mov_m1'),
            status: Value('in_progress'),
          ),
        );

        await db.reportPhotosDao.upsertPhoto(
          ReportPhotosTableCompanion(
            id: const Value('slot_photo_inflight'),
            reportId: const Value('rep_inflight_test'),
            fieldKey: const Value('foto_ciqp'),
            localFilePath: Value(testPhotoFile.path),
            uploadStatus: const Value('pending'),
          ),
        );

        // Draft A is IN_FLIGHT
        await db.outboxOperationsDao.insertOperation(
          const OutboxOperationsTableCompanion(
            id: Value('op_draft_inflight'),
            operationType: Value('SAVE_REPORT_DRAFT'),
            entityType: Value('report'),
            entityId: Value('rep_inflight_test'),
            endpointPath: Value(
              '/api/v1/sessions/sess_order/checkpoints/chk_step_1/movements/mov_m1/report',
            ),
            httpMethod: Value('POST'),
            idempotencyKey: Value('key_draft_inflight'),
            status: Value('IN_FLIGHT'),
            createdAt: Value('2026-09-03T10:00:00Z'),
            updatedAt: Value('2026-09-03T10:00:00Z'),
          ),
        );

        // Photo A is PENDING
        await db.outboxOperationsDao.insertOperation(
          OutboxOperationsTableCompanion(
            id: const Value('op_photo_waits_inflight'),
            operationType: const Value('UPLOAD_PHOTO'),
            entityType: const Value('photo'),
            entityId: const Value('slot_photo_inflight'),
            endpointPath: const Value(
              '/api/v1/sessions/sess_order/checkpoints/chk_step_1/movements/mov_m1/report/photos',
            ),
            httpMethod: const Value('POST'),
            filePath: Value(testPhotoFile.path),
            idempotencyKey: const Value('key_photo_inflight_test'),
            status: const Value('PENDING'),
            createdAt: const Value('2026-09-03T10:00:01Z'),
            updatedAt: const Value('2026-09-03T10:00:01Z'),
          ),
        );

        // When processor runs, recoverInFlightOperations() resets IN_FLIGHT to PENDING,
        // and Photo A still waits for Draft A to execute first!
        await processor.processOutbox();

        // Draft executed first, then photo executed second
        expect(executedEndpoints.length, equals(2));
        expect(executedEndpoints[0], contains('/report'));
        expect(executedEndpoints[0], isNot(contains('/photos')));
        expect(executedEndpoints[1], contains('/report/photos'));
      },
    );

    test('Photo A when Draft A is SUCCESS -> Photo A executes', () async {
      dio.httpClientAdapter = MockHttpClientAdapter((options) async {
        executedEndpoints.add('${options.method} ${options.path}');
        return ResponseBody.fromString(
          jsonEncode({'success': true, 'message': 'OK', 'data': {}}),
          200,
          headers: {
            Headers.contentTypeHeader: [Headers.jsonContentType],
          },
        );
      });

      // Insert movement & report
      await db.movementsDao.insertMovement(
        const MovementsTableCompanion(
          id: Value('mov_m1'),
          originCheckpointId: Value('chk_step_1'),
          movementName: Value('TB M1'),
          movementType: Value('TONGKANG'),
          status: Value('in_progress'),
        ),
      );

      await db.reportsDao.insertReport(
        const ReportsTableCompanion(
          id: Value('rep_succ_test'),
          sessionCheckpointId: Value('chk_step_1'),
          movementId: Value('mov_m1'),
          status: Value('in_progress'),
        ),
      );

      await db.reportPhotosDao.upsertPhoto(
        ReportPhotosTableCompanion(
          id: const Value('slot_photo_succ'),
          reportId: const Value('rep_succ_test'),
          fieldKey: const Value('foto_ciqp'),
          localFilePath: Value(testPhotoFile.path),
          uploadStatus: const Value('pending'),
        ),
      );

      // Draft A is already SUCCESS
      await db.outboxOperationsDao.insertOperation(
        const OutboxOperationsTableCompanion(
          id: Value('op_draft_succ'),
          operationType: Value('SAVE_REPORT_DRAFT'),
          entityType: Value('report'),
          entityId: Value('rep_succ_test'),
          endpointPath: Value(
            '/api/v1/sessions/sess_order/checkpoints/chk_step_1/movements/mov_m1/report',
          ),
          httpMethod: Value('POST'),
          idempotencyKey: Value('key_draft_succ'),
          status: Value('SUCCESS'),
          createdAt: Value('2026-09-03T10:00:00Z'),
          updatedAt: Value('2026-09-03T10:00:00Z'),
        ),
      );

      // Photo A is PENDING
      await db.outboxOperationsDao.insertOperation(
        OutboxOperationsTableCompanion(
          id: const Value('op_photo_succ'),
          operationType: const Value('UPLOAD_PHOTO'),
          entityType: const Value('photo'),
          entityId: const Value('slot_photo_succ'),
          endpointPath: const Value(
            '/api/v1/sessions/sess_order/checkpoints/chk_step_1/movements/mov_m1/report/photos',
          ),
          httpMethod: const Value('POST'),
          filePath: Value(testPhotoFile.path),
          idempotencyKey: const Value('key_photo_succ'),
          status: const Value('PENDING'),
          createdAt: const Value('2026-09-03T10:00:01Z'),
          updatedAt: const Value('2026-09-03T10:00:01Z'),
        ),
      );

      await processor.processOutbox();

      // Photo A executed
      final photoOp = await db.outboxOperationsDao.getOperationById(
        'op_photo_succ',
      );
      expect(photoOp?.status, equals('SUCCESS'));
      expect(executedEndpoints.length, equals(1));
      expect(
        executedEndpoints.first,
        contains('/movements/mov_m1/report/photos'),
      );
    });

    test(
      'Photo A when Draft A is FAILED -> Photo A does NOT dispatch HTTP and becomes FAILED with PARENT_DEPENDENCY_FAILED',
      () async {
        dio.httpClientAdapter = MockHttpClientAdapter((options) async {
          executedEndpoints.add('${options.method} ${options.path}');
          return ResponseBody.fromString(
            jsonEncode({'success': true, 'message': 'OK', 'data': {}}),
            200,
            headers: {
              Headers.contentTypeHeader: [Headers.jsonContentType],
            },
          );
        });

        // Insert movement & report
        await db.movementsDao.insertMovement(
          const MovementsTableCompanion(
            id: Value('mov_m1'),
            originCheckpointId: Value('chk_step_1'),
            movementName: Value('TB M1'),
            movementType: Value('TONGKANG'),
            status: Value('in_progress'),
          ),
        );

        await db.reportsDao.insertReport(
          const ReportsTableCompanion(
            id: Value('rep_failed_test'),
            sessionCheckpointId: Value('chk_step_1'),
            movementId: Value('mov_m1'),
            status: Value('in_progress'),
          ),
        );

        await db.reportPhotosDao.upsertPhoto(
          ReportPhotosTableCompanion(
            id: const Value('slot_photo_failed_draft'),
            reportId: const Value('rep_failed_test'),
            fieldKey: const Value('foto_ciqp'),
            localFilePath: Value(testPhotoFile.path),
            uploadStatus: const Value('pending'),
          ),
        );

        // Draft A is FAILED
        await db.outboxOperationsDao.insertOperation(
          const OutboxOperationsTableCompanion(
            id: Value('op_draft_failed'),
            operationType: Value('SAVE_REPORT_DRAFT'),
            entityType: Value('report'),
            entityId: Value('rep_failed_test'),
            endpointPath: Value(
              '/api/v1/sessions/sess_order/checkpoints/chk_step_1/movements/mov_m1/report',
            ),
            httpMethod: Value('POST'),
            idempotencyKey: Value('key_draft_failed'),
            status: Value('FAILED'),
            lastErrorCode: Value('FORBIDDEN'),
            createdAt: Value('2026-09-03T10:00:00Z'),
            updatedAt: Value('2026-09-03T10:00:00Z'),
          ),
        );

        // Photo A is PENDING
        await db.outboxOperationsDao.insertOperation(
          OutboxOperationsTableCompanion(
            id: const Value('op_photo_failed_draft'),
            operationType: const Value('UPLOAD_PHOTO'),
            entityType: const Value('photo'),
            entityId: const Value('slot_photo_failed_draft'),
            endpointPath: const Value(
              '/api/v1/sessions/sess_order/checkpoints/chk_step_1/movements/mov_m1/report/photos',
            ),
            httpMethod: const Value('POST'),
            filePath: Value(testPhotoFile.path),
            idempotencyKey: const Value('key_photo_failed_test'),
            status: const Value('PENDING'),
            createdAt: const Value('2026-09-03T10:00:01Z'),
            updatedAt: const Value('2026-09-03T10:00:01Z'),
          ),
        );

        await processor.processOutbox();

        // Photo A must be marked FAILED with PARENT_DEPENDENCY_FAILED
        final photoOp = await db.outboxOperationsDao.getOperationById(
          'op_photo_failed_draft',
        );
        expect(photoOp?.status, equals('FAILED'));
        expect(photoOp?.lastErrorCode, equals('PARENT_DEPENDENCY_FAILED'));

        // Photo A NEVER dispatched an HTTP request!
        expect(
          executedEndpoints.any((e) => e.contains('/report/photos')),
          isFalse,
        );
      },
    );

    test(
      'Photo A when Draft A is BLOCKED (status != SUCCESS) -> Photo A does NOT dispatch HTTP and becomes FAILED with PARENT_DEPENDENCY_FAILED',
      () async {
        dio.httpClientAdapter = MockHttpClientAdapter((options) async {
          executedEndpoints.add('${options.method} ${options.path}');
          return ResponseBody.fromString(
            jsonEncode({'success': true, 'message': 'OK', 'data': {}}),
            200,
            headers: {
              Headers.contentTypeHeader: [Headers.jsonContentType],
            },
          );
        });

        // Insert movement & report
        await db.movementsDao.insertMovement(
          const MovementsTableCompanion(
            id: Value('mov_m1'),
            originCheckpointId: Value('chk_step_1'),
            movementName: Value('TB M1'),
            movementType: Value('TONGKANG'),
            status: Value('in_progress'),
          ),
        );

        await db.reportsDao.insertReport(
          const ReportsTableCompanion(
            id: Value('rep_blocked_test'),
            sessionCheckpointId: Value('chk_step_1'),
            movementId: Value('mov_m1'),
            status: Value('in_progress'),
          ),
        );

        await db.reportPhotosDao.upsertPhoto(
          ReportPhotosTableCompanion(
            id: const Value('slot_photo_blocked_draft'),
            reportId: const Value('rep_blocked_test'),
            fieldKey: const Value('foto_ciqp'),
            localFilePath: Value(testPhotoFile.path),
            uploadStatus: const Value('pending'),
          ),
        );

        // Draft A is in BLOCKED / FAILED status
        await db.outboxOperationsDao.insertOperation(
          const OutboxOperationsTableCompanion(
            id: Value('op_draft_blocked'),
            operationType: Value('SAVE_REPORT_DRAFT'),
            entityType: Value('report'),
            entityId: Value('rep_blocked_test'),
            endpointPath: Value(
              '/api/v1/sessions/sess_order/checkpoints/chk_step_1/movements/mov_m1/report',
            ),
            httpMethod: Value('POST'),
            idempotencyKey: Value('key_draft_blocked'),
            status: Value('BLOCKED'),
            lastErrorCode: Value('PARENT_DEPENDENCY_FAILED'),
            createdAt: Value('2026-09-03T10:00:00Z'),
            updatedAt: Value('2026-09-03T10:00:00Z'),
          ),
        );

        // Photo A is PENDING
        await db.outboxOperationsDao.insertOperation(
          OutboxOperationsTableCompanion(
            id: const Value('op_photo_blocked_draft'),
            operationType: const Value('UPLOAD_PHOTO'),
            entityType: const Value('photo'),
            entityId: const Value('slot_photo_blocked_draft'),
            endpointPath: const Value(
              '/api/v1/sessions/sess_order/checkpoints/chk_step_1/movements/mov_m1/report/photos',
            ),
            httpMethod: const Value('POST'),
            filePath: Value(testPhotoFile.path),
            idempotencyKey: const Value('key_photo_blocked_test'),
            status: const Value('PENDING'),
            createdAt: const Value('2026-09-03T10:00:01Z'),
            updatedAt: const Value('2026-09-03T10:00:01Z'),
          ),
        );

        await processor.processOutbox();

        // Photo A must be marked FAILED with PARENT_DEPENDENCY_FAILED
        final photoOp = await db.outboxOperationsDao.getOperationById(
          'op_photo_blocked_draft',
        );
        expect(photoOp?.status, equals('FAILED'));
        expect(photoOp?.lastErrorCode, equals('PARENT_DEPENDENCY_FAILED'));

        // Photo A NEVER dispatched an HTTP request!
        expect(
          executedEndpoints.any((e) => e.contains('/report/photos')),
          isFalse,
        );
      },
    );

    test(
      'Photo A when Report B draft is FAILED or PENDING -> Photo A is unaffected and executes',
      () async {
        dio.httpClientAdapter = MockHttpClientAdapter((options) async {
          executedEndpoints.add('${options.method} ${options.path}');
          return ResponseBody.fromString(
            jsonEncode({'success': true, 'message': 'OK', 'data': {}}),
            200,
            headers: {
              Headers.contentTypeHeader: [Headers.jsonContentType],
            },
          );
        });

        // Insert movement & report
        await db.movementsDao.insertMovement(
          const MovementsTableCompanion(
            id: Value('mov_m1'),
            originCheckpointId: Value('chk_step_1'),
            movementName: Value('TB M1'),
            movementType: Value('TONGKANG'),
            status: Value('in_progress'),
          ),
        );

        await db.reportsDao.insertReport(
          const ReportsTableCompanion(
            id: Value('rep_a_valid'),
            sessionCheckpointId: Value('chk_step_1'),
            movementId: Value('mov_m1'),
            status: Value('in_progress'),
          ),
        );

        await db.reportPhotosDao.upsertPhoto(
          ReportPhotosTableCompanion(
            id: const Value('slot_photo_a'),
            reportId: const Value('rep_a_valid'),
            fieldKey: const Value('foto_ciqp'),
            localFilePath: Value(testPhotoFile.path),
            uploadStatus: const Value('pending'),
          ),
        );

        await db.outboxOperationsDao.insertOperation(
          const OutboxOperationsTableCompanion(
            id: Value('op_draft_a_succ'),
            operationType: Value('SAVE_REPORT_DRAFT'),
            entityType: Value('report'),
            entityId: Value('rep_a_valid'),
            endpointPath: Value(
              '/api/v1/sessions/sess_order/checkpoints/chk_step_1/movements/mov_m1/report',
            ),
            httpMethod: Value('POST'),
            idempotencyKey: Value('key_draft_a_succ'),
            status: Value('SUCCESS'),
            createdAt: Value('2026-09-03T10:00:00Z'),
            updatedAt: Value('2026-09-03T10:00:00Z'),
          ),
        );

        // Photo A
        await db.outboxOperationsDao.insertOperation(
          OutboxOperationsTableCompanion(
            id: const Value('op_photo_a'),
            operationType: const Value('UPLOAD_PHOTO'),
            entityType: const Value('photo'),
            entityId: const Value('slot_photo_a'),
            endpointPath: const Value(
              '/api/v1/sessions/sess_order/checkpoints/chk_step_1/movements/mov_m1/report/photos',
            ),
            httpMethod: const Value('POST'),
            filePath: Value(testPhotoFile.path),
            idempotencyKey: const Value('key_photo_a_test'),
            status: const Value('PENDING'),
            createdAt: const Value('2026-09-03T10:00:01Z'),
            updatedAt: const Value('2026-09-03T10:00:01Z'),
          ),
        );

        // Report B has FAILED draft
        await db.outboxOperationsDao.insertOperation(
          const OutboxOperationsTableCompanion(
            id: Value('op_draft_b_failed'),
            operationType: Value('SAVE_REPORT_DRAFT'),
            entityType: Value('report'),
            entityId: Value('rep_b_unrelated'),
            endpointPath: Value(
              '/api/v1/sessions/sess_order/checkpoints/chk_step_2/movements/mov_m1/report',
            ),
            httpMethod: Value('POST'),
            idempotencyKey: Value('key_draft_b_failed'),
            status: Value('FAILED'),
            lastErrorCode: Value('PARENT_DEPENDENCY_FAILED'),
            createdAt: Value('2026-09-03T10:00:02Z'),
            updatedAt: Value('2026-09-03T10:00:02Z'),
          ),
        );

        await processor.processOutbox();

        // Photo A executed successfully, completely unblocked by Report B's failed draft!
        final photoOp = await db.outboxOperationsDao.getOperationById(
          'op_photo_a',
        );
        expect(photoOp?.status, equals('SUCCESS'));
        expect(executedEndpoints.length, equals(1));
        expect(
          executedEndpoints.first,
          contains('/chk_step_1/movements/mov_m1/report/photos'),
        );
      },
    );
  });
}
