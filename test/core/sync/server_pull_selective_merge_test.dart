import 'dart:convert';
import 'dart:io';
import 'package:dio/dio.dart';
import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gtd_mobile_app/core/database/app_database.dart';
import 'package:gtd_mobile_app/core/network/api_client.dart';
import 'package:gtd_mobile_app/core/network/api_exception.dart';
import 'package:gtd_mobile_app/core/sync/outbox_processor.dart';
import 'package:gtd_mobile_app/features/assignments/data/repositories/offline_assignment_repository.dart';
import 'package:gtd_mobile_app/features/assignments/data/repositories/offline_movement_repository.dart';
import 'package:gtd_mobile_app/features/reports/data/repositories/offline_report_repository.dart';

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
  late OfflineAssignmentRepository assignmentRepo;
  late OfflineMovementRepository movementRepo;
  late OfflineReportRepository reportRepo;
  late Directory tempDir;
  late File testPhotoFile;
  late Future<ResponseBody> Function(RequestOptions options) responseHandler;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('gtd_pull_test_');
    testPhotoFile = File('${tempDir.path}/local_photo.jpg');
    await testPhotoFile.writeAsBytes([1, 2, 3, 4]);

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
    assignmentRepo = OfflineAssignmentRepository(db, apiClient: apiClient);
    movementRepo = OfflineMovementRepository(db, apiClient: apiClient);
    reportRepo = OfflineReportRepository(db, apiClient: apiClient);

    // Seed base user
    await db
        .into(db.usersTable)
        .insert(
          const UsersTableCompanion(
            id: Value('user_worker_1'),
            name: Value('Budi PIC'),
            email: Value('budi@gtd.id'),
            role: Value('field_worker'),
            status: Value('active'),
          ),
        );

    // Seed session and checkpoints
    await db.shippingSessionsDao.insertSession(
      const ShippingSessionsTableCompanion(
        id: Value('sess_1'),
        assignmentNo: Value('ASN-001'),
        cargoName: Value('Batubara'),
        totalQuantity: Value(50000.0),
        unit: Value('MT'),
        status: Value('in_progress'),
        customerName: Value('PT Muara'),
      ),
    );

    await db.sessionCheckpointsDao.insertCheckpoint(
      const SessionCheckpointsTableCompanion(
        id: Value('chk_step1'),
        shippingSessionId: Value('sess_1'),
        sequence: Value(1),
        name: Value('Pemuatan Tongkang (Step 1)'),
        status: Value('in_progress'),
        picUserId: Value('user_worker_1'),
        templateSnapshot: Value(
          '{"fields": [{"key": "seal_no", "label": "No Segel"}]}',
        ),
        isPendingCompletion: Value(false),
      ),
    );

    await db.sessionCheckpointsDao.insertCheckpoint(
      const SessionCheckpointsTableCompanion(
        id: Value('chk_step2'),
        shippingSessionId: Value('sess_1'),
        sequence: Value(2),
        name: Value('Pemberangkatan Tongkang (Step 2)'),
        status: Value('in_progress'),
        picUserId: Value('user_worker_1'),
        templateSnapshot: Value('{"fields": []}'),
        isPendingCompletion: Value(false),
      ),
    );

    await db.sessionCheckpointsDao.insertCheckpoint(
      const SessionCheckpointsTableCompanion(
        id: Value('chk_step3'),
        shippingSessionId: Value('sess_1'),
        sequence: Value(3),
        name: Value('Pemuatan Truck (Step 3)'),
        status: Value('in_progress'),
        picUserId: Value('user_worker_1'),
        templateSnapshot: Value('{"fields": []}'),
        isPendingCompletion: Value(false),
      ),
    );

    await db.sessionCheckpointsDao.insertCheckpoint(
      const SessionCheckpointsTableCompanion(
        id: Value('chk_step4'),
        shippingSessionId: Value('sess_1'),
        sequence: Value(4),
        name: Value('Pemberangkatan Truck (Step 4)'),
        status: Value('in_progress'),
        picUserId: Value('user_worker_1'),
        templateSnapshot: Value('{"fields": []}'),
        isPendingCompletion: Value(false),
      ),
    );
  });

  tearDown(() async {
    await db.close();
    if (tempDir.existsSync()) {
      await tempDir.delete(recursive: true);
    }
  });

  group('A. Session Refresh', () {
    test('A1. inserts new server session into SQLite', () async {
      responseHandler = (options) async {
        expect(options.path, '/sessions');
        return ResponseBody.fromString(
          jsonEncode({
            'success': true,
            'message': 'OK',
            'data': [
              {
                'id': 'sess_server_new',
                'assignment_no': 'ASN-999',
                'cargo_name': 'Nikel',
                'total_quantity': 15000,
                'unit': 'MT',
                'status': 'in_progress',
                'origin': 'Pelabuhan Kolaka',
              },
            ],
            'pagination': {'current_page': 1, 'per_page': 15, 'total': 1},
          }),
          200,
          headers: {
            'content-type': ['application/json'],
          },
        );
      };

      await assignmentRepo.refreshAssignments();

      final newSession = await db.shippingSessionsDao.getSessionById(
        'sess_server_new',
      );
      expect(newSession, isNotNull);
      expect(newSession!.assignmentNo, 'ASN-999');
      expect(newSession.cargoName, 'Nikel');
      expect(newSession.customerName, 'Pelabuhan Kolaka');
    });

    test('A2. updates clean session with latest server metadata', () async {
      responseHandler = (options) async {
        return ResponseBody.fromString(
          jsonEncode({
            'success': true,
            'message': 'OK',
            'data': [
              {
                'id': 'sess_1',
                'assignment_no': 'ASN-001',
                'cargo_name': 'Batubara Premium',
                'total_quantity': 55000,
                'unit': 'MT',
                'status': 'completed',
                'destination': 'PLTU Suralaya',
              },
            ],
          }),
          200,
          headers: {
            'content-type': ['application/json'],
          },
        );
      };

      await assignmentRepo.refreshAssignments();

      final session = await db.shippingSessionsDao.getSessionById('sess_1');
      expect(session!.cargoName, 'Batubara Premium');
      expect(session.totalQuantity, 55000.0);
      expect(session.status, 'completed');
      expect(session.customerName, 'PLTU Suralaya');
    });

    test(
      'A3. does not delete local session absent from current response',
      () async {
        // sess_1 already exists in SQLite
        responseHandler = (options) async {
          return ResponseBody.fromString(
            jsonEncode({
              'success': true,
              'message': 'OK',
              'data': [
                {
                  'id': 'sess_other',
                  'assignment_no': 'ASN-OTHER',
                  'cargo_name': 'Bauksit',
                  'total_quantity': 2000,
                  'unit': 'MT',
                  'status': 'in_progress',
                },
              ],
            }),
            200,
            headers: {
              'content-type': ['application/json'],
            },
          );
        };

        await assignmentRepo.refreshAssignments();

        // Verify sess_1 still exists (selective merge, never truncate)
        final session1 = await db.shippingSessionsDao.getSessionById('sess_1');
        expect(session1, isNotNull);

        final other = await db.shippingSessionsDao.getSessionById('sess_other');
        expect(other, isNotNull);
      },
    );

    test(
      'A4. pagination partial page handled correctly without data loss',
      () async {
        responseHandler = (options) async {
          return ResponseBody.fromString(
            jsonEncode({
              'success': true,
              'message': 'OK',
              'data': [
                {
                  'id': 'sess_p1_item1',
                  'assignment_no': 'ASN-P1',
                  'cargo_name': 'Kargo P1',
                  'total_quantity': 100,
                  'unit': 'MT',
                  'status': 'in_progress',
                },
              ],
              'pagination': {'current_page': 1, 'per_page': 1, 'total': 10},
            }),
            200,
            headers: {
              'content-type': ['application/json'],
            },
          );
        };

        await assignmentRepo.refreshAssignments();

        expect(
          await db.shippingSessionsDao.getSessionById('sess_1'),
          isNotNull,
        );
        expect(
          await db.shippingSessionsDao.getSessionById('sess_p1_item1'),
          isNotNull,
        );
      },
    );

    test(
      'A5. pagination multi-page traversal retrieves all available pages',
      () async {
        responseHandler = (options) async {
          final page = options.queryParameters['page'] ?? 1;
          if (page == 1) {
            return ResponseBody.fromString(
              jsonEncode({
                'success': true,
                'message': 'OK',
                'data': [
                  {
                    'id': 'sess_page_1',
                    'assignment_no': 'ASN-PAGE-1',
                    'cargo_name': 'Kargo Hal 1',
                    'total_quantity': 1000,
                    'unit': 'MT',
                    'status': 'in_progress',
                  },
                ],
                'meta': {
                  'current_page': 1,
                  'last_page': 2,
                  'per_page': 50,
                  'total': 2,
                },
              }),
              200,
              headers: {
                'content-type': ['application/json'],
              },
            );
          } else {
            return ResponseBody.fromString(
              jsonEncode({
                'success': true,
                'message': 'OK',
                'data': [
                  {
                    'id': 'sess_page_2',
                    'assignment_no': 'ASN-PAGE-2',
                    'cargo_name': 'Kargo Hal 2',
                    'total_quantity': 2000,
                    'unit': 'MT',
                    'status': 'in_progress',
                  },
                ],
                'meta': {
                  'current_page': 2,
                  'last_page': 2,
                  'per_page': 50,
                  'total': 2,
                },
              }),
              200,
              headers: {
                'content-type': ['application/json'],
              },
            );
          }
        };

        await assignmentRepo.refreshAssignments();

        // 1. Pre-existing local record must remain
        expect(
          await db.shippingSessionsDao.getSessionById('sess_1'),
          isNotNull,
        );

        // 2. Both pages must be merged into Drift
        final p1 = await db.shippingSessionsDao.getSessionById('sess_page_1');
        final p2 = await db.shippingSessionsDao.getSessionById('sess_page_2');
        expect(p1, isNotNull);
        expect(p1!.assignmentNo, 'ASN-PAGE-1');
        expect(p2, isNotNull);
        expect(p2!.assignmentNo, 'ASN-PAGE-2');

        // 3. No outbox operations created
        final ops = await db.outboxOperationsDao.getAllOperations();
        expect(ops.isEmpty, true);
      },
    );

    test(
      'A6. pruneStaleSessions removes obsolete clean sessions after authoritative pull',
      () async {
        await db.shippingSessionsDao.insertSession(
          const ShippingSessionsTableCompanion(
            id: Value('sess_obsolete'),
            assignmentNo: Value('ASN-OLD-999'),
            cargoName: Value('Besi Tua'),
            totalQuantity: Value(1000.0),
            unit: Value('MT'),
            status: Value('in_progress'),
            customerName: Value('PT Lama'),
          ),
        );

        responseHandler = (options) async {
          return ResponseBody.fromString(
            jsonEncode({
              'success': true,
              'message': 'OK',
              'data': [
                {
                  'id': 'sess_1',
                  'assignment_no': 'ASN-001',
                  'cargo_name': 'Batubara',
                  'total_quantity': 50000,
                  'unit': 'MT',
                  'status': 'in_progress',
                },
              ],
              'meta': {
                'current_page': 1,
                'last_page': 1,
                'per_page': 50,
                'total': 1,
              },
            }),
            200,
            headers: {
              'content-type': ['application/json'],
            },
          );
        };

        await assignmentRepo.refreshAssignments(pruneStaleSessions: true);

        expect(
          await db.shippingSessionsDao.getSessionById('sess_1'),
          isNotNull,
        );
        expect(
          await db.shippingSessionsDao.getSessionById('sess_obsolete'),
          isNull,
        );
      },
    );

    test(
      'A7. pruneStaleSessions preserves local session with pending local edits or outbox ops',
      () async {
        await db.shippingSessionsDao.insertSession(
          const ShippingSessionsTableCompanion(
            id: Value('sess_dirty'),
            assignmentNo: Value('ASN-DIRTY'),
            cargoName: Value('Pasir'),
            totalQuantity: Value(500.0),
            unit: Value('MT'),
            status: Value('in_progress'),
            customerName: Value('PT Dirty'),
          ),
        );
        await db.sessionCheckpointsDao.insertCheckpoint(
          const SessionCheckpointsTableCompanion(
            id: Value('chk_dirty_1'),
            shippingSessionId: Value('sess_dirty'),
            sequence: Value(1),
            name: Value('Step 1'),
            status: Value('in_progress'),
            templateSnapshot: Value('{"fields": []}'),
            isPendingCompletion: Value(true),
          ),
        );

        responseHandler = (options) async {
          return ResponseBody.fromString(
            jsonEncode({
              'success': true,
              'message': 'OK',
              'data': [
                {
                  'id': 'sess_1',
                  'assignment_no': 'ASN-001',
                  'cargo_name': 'Batubara',
                  'total_quantity': 50000,
                  'unit': 'MT',
                  'status': 'in_progress',
                },
              ],
              'meta': {
                'current_page': 1,
                'last_page': 1,
                'per_page': 50,
                'total': 1,
              },
            }),
            200,
            headers: {
              'content-type': ['application/json'],
            },
          );
        };

        await assignmentRepo.refreshAssignments(pruneStaleSessions: true);

        expect(
          await db.shippingSessionsDao.getSessionById('sess_dirty'),
          isNotNull,
        );
      },
    );

    test(
      'A8. pruneStaleSessions skips pruning if response lacks authoritative pagination metadata',
      () async {
        responseHandler = (options) async {
          return ResponseBody.fromString(
            jsonEncode({
              'success': true,
              'message': 'OK',
              'data': [
                {
                  'id': 'sess_partial_only',
                  'assignment_no': 'ASN-PARTIAL',
                  'cargo_name': 'Semen',
                  'total_quantity': 300,
                  'unit': 'MT',
                  'status': 'in_progress',
                },
              ],
            }),
            200,
            headers: {
              'content-type': ['application/json'],
            },
          );
        };

        await assignmentRepo.refreshAssignments(pruneStaleSessions: true);

        expect(
          await db.shippingSessionsDao.getSessionById('sess_1'),
          isNotNull,
        );
        expect(
          await db.shippingSessionsDao.getSessionById('sess_partial_only'),
          isNotNull,
        );
      },
    );
  });

  group('B. Checkpoint Refresh', () {
    test(
      'B1. updates clean checkpoint metadata and inserts new PIC user',
      () async {
        responseHandler = (options) async {
          return ResponseBody.fromString(
            jsonEncode({
              'success': true,
              'message': 'OK',
              'data': {
                'id': 'chk_step1',
                'shipping_session_id': 'sess_1',
                'sequence': 1,
                'name': 'Pemuatan Tongkang (Updated Name)',
                'status': 'in_progress',
                'pic': {
                  'id': 'user_new_pic',
                  'name': 'Siti Staff',
                  'email': 'siti@gtd.id',
                },
                'template_snapshot': {'version': '2.0'},
              },
            }),
            200,
            headers: {
              'content-type': ['application/json'],
            },
          );
        };

        await assignmentRepo.refreshCheckpoint('sess_1', 'chk_step1');

        final chk = await db.sessionCheckpointsDao.getCheckpointById(
          'chk_step1',
        );
        expect(chk!.name, 'Pemuatan Tongkang (Updated Name)');
        expect(chk.picUserId, 'user_new_pic');
        expect(chk.templateSnapshot, '{"version":"2.0"}');

        // Verify user was inserted
        final picUser = await (db.select(
          db.usersTable,
        )..where((t) => t.id.equals('user_new_pic'))).getSingleOrNull();
        expect(picUser, isNotNull);
        expect(picUser!.name, 'Siti Staff');
      },
    );

    test('B2. pending completion survives server in_progress', () async {
      // Local user requested completion
      await db.sessionCheckpointsDao.setPendingCompletion('chk_step1', true);

      responseHandler = (options) async {
        return ResponseBody.fromString(
          jsonEncode({
            'success': true,
            'message': 'OK',
            'data': {
              'id': 'chk_step1',
              'shipping_session_id': 'sess_1',
              'sequence': 1,
              'name': 'Step 1',
              'status': 'in_progress',
            },
          }),
          200,
          headers: {
            'content-type': ['application/json'],
          },
        );
      };

      await assignmentRepo.refreshCheckpoint('sess_1', 'chk_step1');

      final chk = await db.sessionCheckpointsDao.getCheckpointById('chk_step1');
      expect(chk!.isPendingCompletion, true);
      expect(chk.status, 'in_progress');
    });

    test('B3. completed server state clears pending completion', () async {
      await db.sessionCheckpointsDao.setPendingCompletion('chk_step1', true);

      responseHandler = (options) async {
        return ResponseBody.fromString(
          jsonEncode({
            'success': true,
            'message': 'OK',
            'data': {
              'id': 'chk_step1',
              'shipping_session_id': 'sess_1',
              'sequence': 1,
              'name': 'Step 1',
              'status': 'completed',
            },
          }),
          200,
          headers: {
            'content-type': ['application/json'],
          },
        );
      };

      await assignmentRepo.refreshCheckpoint('sess_1', 'chk_step1');

      final chk = await db.sessionCheckpointsDao.getCheckpointById('chk_step1');
      expect(chk!.status, 'completed');
      expect(chk.isPendingCompletion, false);
    });
  });

  group('C. Movement Refresh', () {
    test('C1. new server movement inserted into SQLite', () async {
      responseHandler = (options) async {
        return ResponseBody.fromString(
          jsonEncode({
            'success': true,
            'message': 'OK',
            'data': [
              {
                'id': 'mov_server_1',
                'session_checkpoint_id': 'chk_step1',
                'movement_name': 'TK Marine 01',
                'movement_type': 'TONGKANG',
                'parent_movement_id': null,
                'sequence': 1,
                'status': 'in_progress',
              },
            ],
          }),
          200,
          headers: {
            'content-type': ['application/json'],
          },
        );
      };

      await movementRepo.refreshMovementsForCheckpoint(
        sessionId: 'sess_1',
        sequence: 1,
        checkpointId: 'chk_step1',
      );

      final mov = await db.movementsDao.getMovementById('mov_server_1');
      expect(mov, isNotNull);
      expect(mov!.movementName, 'TK Marine 01');
      expect(mov.isPendingSync, false);
    });

    test('C2. clean movement updated with server authoritative data', () async {
      await db.movementsDao.insertMovement(
        const MovementsTableCompanion(
          id: Value('mov_clean_1'),
          originCheckpointId: Value('chk_step1'),
          movementName: Value('TK Old Name'),
          movementType: Value('TONGKANG'),
          sequence: Value(1),
          status: Value('in_progress'),
          isPendingSync: Value(false),
        ),
      );

      responseHandler = (options) async {
        return ResponseBody.fromString(
          jsonEncode({
            'success': true,
            'message': 'OK',
            'data': [
              {
                'id': 'mov_clean_1',
                'session_checkpoint_id': 'chk_step1',
                'movement_name': 'TK Confirmed Name',
                'movement_type': 'TONGKANG',
                'sequence': 1,
                'status': 'completed',
              },
            ],
          }),
          200,
          headers: {
            'content-type': ['application/json'],
          },
        );
      };

      await movementRepo.refreshMovementsForCheckpoint(
        sessionId: 'sess_1',
        sequence: 1,
        checkpointId: 'chk_step1',
      );

      final mov = await db.movementsDao.getMovementById('mov_clean_1');
      expect(mov!.movementName, 'TK Confirmed Name');
      expect(mov.status, 'completed');
      expect(mov.isPendingSync, false);
    });

    test('C3. pending movement name preserved when local is dirty', () async {
      await db.movementsDao.insertMovement(
        const MovementsTableCompanion(
          id: Value('mov_dirty_1'),
          originCheckpointId: Value('chk_step1'),
          movementName: Value('TK Edited Offline'),
          movementType: Value('TONGKANG'),
          sequence: Value(1),
          status: Value('in_progress'),
          isPendingSync: Value(true), // DIRTY!
        ),
      );

      responseHandler = (options) async {
        return ResponseBody.fromString(
          jsonEncode({
            'success': true,
            'message': 'OK',
            'data': [
              {
                'id': 'mov_dirty_1',
                'session_checkpoint_id': 'chk_step1',
                'movement_name': 'TK Server Stale Name',
                'movement_type': 'TONGKANG',
                'sequence': 1,
                'status': 'in_progress',
              },
            ],
          }),
          200,
          headers: {
            'content-type': ['application/json'],
          },
        );
      };

      await movementRepo.refreshMovementsForCheckpoint(
        sessionId: 'sess_1',
        sequence: 1,
        checkpointId: 'chk_step1',
      );

      final mov = await db.movementsDao.getMovementById('mov_dirty_1');
      expect(mov!.movementName, 'TK Edited Offline'); // PRESERVED!
      expect(mov.isPendingSync, true);
    });

    test(
      'C4. in-flight update preserved when UPDATE_MOVEMENT active in outbox',
      () async {
        await db.movementsDao.insertMovement(
          const MovementsTableCompanion(
            id: Value('mov_inflight_1'),
            originCheckpointId: Value('chk_step1'),
            movementName: Value('TK In-Flight Local Name'),
            movementType: Value('TONGKANG'),
            sequence: Value(1),
            status: Value('in_progress'),
            isPendingSync: Value(false),
          ),
        );

        await db.outboxOperationsDao.insertOperation(
          OutboxOperationsTableCompanion(
            id: const Value('op_upd_1'),
            operationType: const Value('UPDATE_MOVEMENT'),
            entityType: const Value('movement'),
            entityId: const Value('mov_inflight_1'),
            endpointPath: const Value('/movements/mov_inflight_1'),
            httpMethod: const Value('PATCH'),
            payloadJson: const Value('{}'),
            idempotencyKey: const Value('idem_upd_1'),
            status: const Value('IN_FLIGHT'),
            createdAt: Value(DateTime.now().toUtc().toIso8601String()),
            updatedAt: Value(DateTime.now().toUtc().toIso8601String()),
          ),
        );

        responseHandler = (options) async {
          return ResponseBody.fromString(
            jsonEncode({
              'success': true,
              'message': 'OK',
              'data': [
                {
                  'id': 'mov_inflight_1',
                  'session_checkpoint_id': 'chk_step1',
                  'movement_name': 'TK Server Stale Name',
                  'movement_type': 'TONGKANG',
                  'sequence': 1,
                  'status': 'in_progress',
                },
              ],
            }),
            200,
            headers: {
              'content-type': ['application/json'],
            },
          );
        };

        await movementRepo.refreshMovementsForCheckpoint(
          sessionId: 'sess_1',
          sequence: 1,
          checkpointId: 'chk_step1',
        );

        final mov = await db.movementsDao.getMovementById('mov_inflight_1');
        expect(mov!.movementName, 'TK In-Flight Local Name'); // PRESERVED!
        expect(mov.isPendingSync, true);
      },
    );

    test(
      'C4b. FAILED update preserved when UPDATE_MOVEMENT status is FAILED',
      () async {
        await db.movementsDao.insertMovement(
          const MovementsTableCompanion(
            id: Value('mov_failed_1'),
            originCheckpointId: Value('chk_step1'),
            movementName: Value('Local Name'),
            movementType: Value('TONGKANG'),
            sequence: Value(1),
            status: Value('in_progress'),
            isPendingSync: Value(false),
          ),
        );

        await db.outboxOperationsDao.insertOperation(
          OutboxOperationsTableCompanion(
            id: const Value('op_upd_failed_1'),
            operationType: const Value('UPDATE_MOVEMENT'),
            entityType: const Value('movement'),
            entityId: const Value('mov_failed_1'),
            endpointPath: const Value('/movements/mov_failed_1'),
            httpMethod: const Value('PATCH'),
            payloadJson: const Value('{}'),
            idempotencyKey: const Value('idem_upd_failed_1'),
            status: const Value('FAILED'),
            createdAt: Value(DateTime.now().toUtc().toIso8601String()),
            updatedAt: Value(DateTime.now().toUtc().toIso8601String()),
          ),
        );

        responseHandler = (options) async {
          return ResponseBody.fromString(
            jsonEncode({
              'success': true,
              'message': 'OK',
              'data': [
                {
                  'id': 'mov_failed_1',
                  'session_checkpoint_id': 'chk_step1',
                  'movement_name': 'Old Server Name',
                  'movement_type': 'TONGKANG',
                  'sequence': 1,
                  'status': 'in_progress',
                },
              ],
            }),
            200,
            headers: {
              'content-type': ['application/json'],
            },
          );
        };

        await movementRepo.refreshMovementsForCheckpoint(
          sessionId: 'sess_1',
          sequence: 1,
          checkpointId: 'chk_step1',
        );

        final mov = await db.movementsDao.getMovementById('mov_failed_1');
        expect(
          mov!.movementName,
          'Local Name',
        ); // PRESERVED against stale server!
        expect(mov.isPendingSync, true);
      },
    );

    test(
      'C4c. updateMovementName sets isPendingSync=true and inserts outbox atomically',
      () async {
        await db.movementsDao.insertMovement(
          const MovementsTableCompanion(
            id: Value('mov_prod_test_1'),
            originCheckpointId: Value('chk_step1'),
            movementName: Value('Initial Name'),
            movementType: Value('TONGKANG'),
            sequence: Value(1),
            status: Value('in_progress'),
            isPendingSync: Value(false),
          ),
        );

        // Call actual production method
        await movementRepo.updateMovementName(
          sessionId: 'sess_1',
          movementId: 'mov_prod_test_1',
          newName: 'New Local Name',
        );

        final mov = await db.movementsDao.getMovementById('mov_prod_test_1');
        expect(mov!.movementName, 'New Local Name');
        expect(mov.isPendingSync, true); // Verified dirty flag set atomically!

        final ops = await db.outboxOperationsDao.getAllOperations();
        final updateOp = ops.firstWhere((o) => o.entityId == 'mov_prod_test_1');
        expect(updateOp.operationType, 'UPDATE_MOVEMENT');
        expect(updateOp.status, 'PENDING');
      },
    );

    test(
      'C5. offline-created movement absent from server is NEVER deleted',
      () async {
        await db.movementsDao.insertMovement(
          const MovementsTableCompanion(
            id: Value('mov_offline_created_ulid'),
            originCheckpointId: Value('chk_step1'),
            movementName: Value('TK Offline Created'),
            movementType: Value('TONGKANG'),
            sequence: Value(1),
            status: Value('in_progress'),
            isPendingSync: Value(true),
          ),
        );

        responseHandler = (options) async {
          return ResponseBody.fromString(
            jsonEncode({
              'success': true,
              'message': 'OK',
              'data': [
                {
                  'id': 'mov_other_server',
                  'session_checkpoint_id': 'chk_step1',
                  'movement_name': 'TK Other',
                  'movement_type': 'TONGKANG',
                  'sequence': 2,
                  'status': 'in_progress',
                },
              ],
            }),
            200,
            headers: {
              'content-type': ['application/json'],
            },
          );
        };

        await movementRepo.refreshMovementsForCheckpoint(
          sessionId: 'sess_1',
          sequence: 1,
          checkpointId: 'chk_step1',
        );

        final offlineMov = await db.movementsDao.getMovementById(
          'mov_offline_created_ulid',
        );
        expect(offlineMov, isNotNull); // Retained!
      },
    );

    test(
      'C6. Step 1/2 reuse preserved and parent movement unchanged',
      () async {
        // Seed Step 1 Tongkang M1
        await db.movementsDao.insertMovement(
          const MovementsTableCompanion(
            id: Value('M1_TONGKANG'),
            originCheckpointId: Value('chk_step1'),
            movementName: Value('TK Reused M1'),
            movementType: Value('TONGKANG'),
            sequence: Value(1),
            status: Value('in_progress'),
            isPendingSync: Value(false),
          ),
        );

        // Seed Step 3 Truck M2 with parent = M1
        await db.movementsDao.insertMovement(
          const MovementsTableCompanion(
            id: Value('M2_TRUCK'),
            originCheckpointId: Value('chk_step3'),
            parentMovementId: Value('M1_TONGKANG'),
            movementName: Value('DT 101'),
            movementType: Value('TRUCK'),
            sequence: Value(1),
            status: Value('in_progress'),
            isPendingSync: Value(false),
          ),
        );

        responseHandler = (options) async {
          return ResponseBody.fromString(
            jsonEncode({
              'success': true,
              'message': 'OK',
              'data': [
                {
                  'id': 'M1_TONGKANG',
                  'session_checkpoint_id': 'chk_step1',
                  'movement_name': 'TK Reused M1',
                  'movement_type': 'TONGKANG',
                  'sequence': 1,
                  'status': 'in_progress',
                },
              ],
            }),
            200,
            headers: {
              'content-type': ['application/json'],
            },
          );
        };

        // Refresh Step 2 (which reuses Step 1 M1)
        await movementRepo.refreshMovementsForCheckpoint(
          sessionId: 'sess_1',
          sequence: 2,
          checkpointId: 'chk_step2',
        );

        // Verify no duplicate movement created
        final allMovements = await db.movementsDao
            .getMovementsByOriginCheckpoint('chk_step1');
        expect(allMovements.length, 1);
        expect(allMovements.first.id, 'M1_TONGKANG');

        // Verify M2 parent remains M1
        final m2 = await db.movementsDao.getMovementById('M2_TRUCK');
        expect(m2!.parentMovementId, 'M1_TONGKANG');
      },
    );
  });

  group('D. Report Refresh & Compound Identity', () {
    setUp(() async {
      // Seed M1 movement
      await db.movementsDao.insertMovement(
        const MovementsTableCompanion(
          id: Value('M1'),
          originCheckpointId: Value('chk_step1'),
          movementName: Value('TK 01'),
          movementType: Value('TONGKANG'),
          sequence: Value(1),
          status: Value('in_progress'),
          isPendingSync: Value(false),
        ),
      );

      // Seed Report A for Step 1 + M1
      await db.reportsDao.insertReport(
        const ReportsTableCompanion(
          id: Value('rep_step1_M1'),
          sessionCheckpointId: Value('chk_step1'),
          movementId: Value('M1'),
          status: Value('in_progress'),
          notes: Value('Notes Step 1'),
          isPendingSync: Value(false),
          isPendingCompletion: Value(false),
        ),
      );

      // Seed Report B for Step 2 + M1
      await db.reportsDao.insertReport(
        const ReportsTableCompanion(
          id: Value('rep_step2_M1'),
          sessionCheckpointId: Value('chk_step2'),
          movementId: Value('M1'),
          status: Value('in_progress'),
          notes: Value('Notes Step 2'),
          isPendingSync: Value(false),
          isPendingCompletion: Value(false),
        ),
      );
    });

    test(
      'D1. compound identity keeps Step 1/M1 and Step 2/M1 completely separate',
      () async {
        responseHandler = (options) async {
          expect(
            options.path,
            contains('/checkpoints/chk_step1/movements/M1/report'),
          );
          return ResponseBody.fromString(
            jsonEncode({
              'success': true,
              'message': 'OK',
              'data': {
                'id': 'rep_step1_M1',
                'session_checkpoint_id': 'chk_step1',
                'movement_id': 'M1',
                'status': 'completed',
                'notes': 'Server Confirmed Step 1 Notes',
                'values': {'seal_no': 'SL-123'},
                'photos': [],
              },
            }),
            200,
            headers: {
              'content-type': ['application/json'],
            },
          );
        };

        await reportRepo.refreshReport(
          sessionId: 'sess_1',
          checkpointId: 'chk_step1',
          movementId: 'M1',
        );

        // Report A is updated
        final repA = await db.reportsDao.getReportById('rep_step1_M1');
        expect(repA!.status, 'completed');
        expect(repA.notes, 'Server Confirmed Step 1 Notes');

        // Report B is completely untouched!
        final repB = await db.reportsDao.getReportById('rep_step2_M1');
        expect(repB!.status, 'in_progress');
        expect(repB.notes, 'Notes Step 2');
      },
    );

    test(
      'D2. pending draft values and notes are preserved when local is dirty',
      () async {
        await db.reportsDao.setPendingSync('rep_step1_M1', true);
        await db.reportValuesDao.upsertValue(
          const ReportValuesTableCompanion(
            reportId: Value('rep_step1_M1'),
            fieldKey: Value('seal_no'),
            fieldValue: Value('LOCAL_DIRTY_SEAL'),
          ),
        );

        responseHandler = (options) async {
          return ResponseBody.fromString(
            jsonEncode({
              'success': true,
              'message': 'OK',
              'data': {
                'id': 'rep_step1_M1',
                'session_checkpoint_id': 'chk_step1',
                'movement_id': 'M1',
                'status': 'in_progress',
                'notes': 'Server Stale Notes',
                'values': {'seal_no': 'SERVER_STALE_SEAL'},
                'photos': [],
              },
            }),
            200,
            headers: {
              'content-type': ['application/json'],
            },
          );
        };

        await reportRepo.refreshReport(
          sessionId: 'sess_1',
          checkpointId: 'chk_step1',
          movementId: 'M1',
        );

        final repA = await db.reportsDao.getReportById('rep_step1_M1');
        expect(repA!.notes, 'Notes Step 1'); // Preserved!
        expect(repA.isPendingSync, true);

        final val = await db.reportValuesDao.getValue(
          'rep_step1_M1',
          'seal_no',
        );
        expect(val!.fieldValue, 'LOCAL_DIRTY_SEAL'); // Preserved!
      },
    );

    test(
      'D2b. FAILED SAVE_REPORT_DRAFT preserves local report draft and values',
      () async {
        // Seed a distinct movement for this test case to avoid UNIQUE constraint
        await db.movementsDao.insertMovement(
          const MovementsTableCompanion(
            id: Value('M_FAILED_DRAFT'),
            originCheckpointId: Value('chk_step1'),
            movementName: Value('TK Failed Draft'),
            movementType: Value('TONGKANG'),
            sequence: Value(99),
            status: Value('in_progress'),
            isPendingSync: Value(false),
          ),
        );

        // Local report has isPendingSync = false initially, but has a FAILED outbox operation
        await db.reportsDao.insertReport(
          const ReportsTableCompanion(
            id: Value('rep_failed_draft_1'),
            sessionCheckpointId: Value('chk_step1'),
            movementId: Value('M_FAILED_DRAFT'),
            status: Value('in_progress'),
            notes: Value('Local Failed Draft Notes'),
            isPendingSync: Value(false),
            isPendingCompletion: Value(false),
          ),
        );

        await db.reportValuesDao.upsertValue(
          const ReportValuesTableCompanion(
            reportId: Value('rep_failed_draft_1'),
            fieldKey: Value('seal_no'),
            fieldValue: Value('LOCAL_FAILED_DRAFT_SEAL'),
          ),
        );

        await db.outboxOperationsDao.insertOperation(
          OutboxOperationsTableCompanion(
            id: const Value('op_failed_draft_1'),
            operationType: const Value('SAVE_REPORT_DRAFT'),
            entityType: const Value('report'),
            entityId: const Value('rep_failed_draft_1'),
            endpointPath: const Value('/reports/rep_failed_draft_1'),
            httpMethod: const Value('POST'),
            payloadJson: const Value('{}'),
            idempotencyKey: const Value('idem_failed_draft_1'),
            status: const Value('FAILED'),
            createdAt: Value(DateTime.now().toUtc().toIso8601String()),
            updatedAt: Value(DateTime.now().toUtc().toIso8601String()),
          ),
        );

        responseHandler = (options) async {
          return ResponseBody.fromString(
            jsonEncode({
              'success': true,
              'message': 'OK',
              'data': {
                'id': 'rep_failed_draft_1',
                'session_checkpoint_id': 'chk_step1',
                'movement_id': 'M_FAILED_DRAFT',
                'status': 'in_progress',
                'notes': 'Stale Server Notes',
                'values': {'seal_no': 'SERVER_STALE_SEAL'},
                'photos': [],
              },
            }),
            200,
            headers: {
              'content-type': ['application/json'],
            },
          );
        };

        await reportRepo.refreshReport(
          sessionId: 'sess_1',
          checkpointId: 'chk_step1',
          movementId: 'M_FAILED_DRAFT',
        );

        final rep = await db.reportsDao.getReportById('rep_failed_draft_1');
        expect(rep!.notes, 'Local Failed Draft Notes'); // Local preserved!
        expect(rep.isPendingSync, true);

        final val = await db.reportValuesDao.getValue(
          'rep_failed_draft_1',
          'seal_no',
        );
        expect(val!.fieldValue, 'LOCAL_FAILED_DRAFT_SEAL'); // Value preserved!
      },
    );

    test('D3. pending completion survives server in_progress', () async {
      await db.reportsDao.setPendingCompletion('rep_step1_M1', true);

      responseHandler = (options) async {
        return ResponseBody.fromString(
          jsonEncode({
            'success': true,
            'message': 'OK',
            'data': {
              'id': 'rep_step1_M1',
              'session_checkpoint_id': 'chk_step1',
              'movement_id': 'M1',
              'status': 'in_progress',
              'values': {},
              'photos': [],
            },
          }),
          200,
          headers: {
            'content-type': ['application/json'],
          },
        );
      };

      await reportRepo.refreshReport(
        sessionId: 'sess_1',
        checkpointId: 'chk_step1',
        movementId: 'M1',
      );

      final repA = await db.reportsDao.getReportById('rep_step1_M1');
      expect(repA!.isPendingCompletion, true);
    });

    test('D4. completed server state reconciles report completion', () async {
      await db.reportsDao.setPendingCompletion('rep_step1_M1', true);

      responseHandler = (options) async {
        return ResponseBody.fromString(
          jsonEncode({
            'success': true,
            'message': 'OK',
            'data': {
              'id': 'rep_step1_M1',
              'session_checkpoint_id': 'chk_step1',
              'movement_id': 'M1',
              'status': 'completed',
              'values': {},
              'photos': [],
            },
          }),
          200,
          headers: {
            'content-type': ['application/json'],
          },
        );
      };

      await reportRepo.refreshReport(
        sessionId: 'sess_1',
        checkpointId: 'chk_step1',
        movementId: 'M1',
      );

      final repA = await db.reportsDao.getReportById('rep_step1_M1');
      expect(repA!.status, 'completed');
      expect(repA.isPendingCompletion, false);
    });
  });

  group('F. Photo Refresh & Retake Race Protection', () {
    setUp(() async {
      await db.movementsDao.insertMovement(
        const MovementsTableCompanion(
          id: Value('M1'),
          originCheckpointId: Value('chk_step1'),
          movementName: Value('TK 01'),
          movementType: Value('TONGKANG'),
          sequence: Value(1),
          status: Value('in_progress'),
          isPendingSync: Value(false),
        ),
      );

      await db.reportsDao.insertReport(
        const ReportsTableCompanion(
          id: Value('rep_1'),
          sessionCheckpointId: Value('chk_step1'),
          movementId: Value('M1'),
          status: Value('in_progress'),
          isPendingSync: Value(false),
          isPendingCompletion: Value(false),
        ),
      );
    });

    test(
      'F1. pending local photo and physical file are preserved on refresh',
      () async {
        // Local slot has pending captured photo
        await db.reportPhotosDao.upsertPhoto(
          ReportPhotosTableCompanion(
            id: const Value('photo_slot_1'),
            reportId: const Value('rep_1'),
            fieldKey: const Value('draft_survey'),
            localFilePath: Value(testPhotoFile.path),
            uploadStatus: const Value('pending'),
          ),
        );

        responseHandler = (options) async {
          return ResponseBody.fromString(
            jsonEncode({
              'success': true,
              'message': 'OK',
              'data': {
                'id': 'rep_1',
                'session_checkpoint_id': 'chk_step1',
                'movement_id': 'M1',
                'status': 'in_progress',
                'values': {},
                'photos': [
                  {
                    'id': 'server_photo_id',
                    'field_key': 'draft_survey',
                    'photo_url': 'https://s3.example.com/photos/old_survey.jpg',
                    'caption': 'Old Survey',
                  },
                ],
              },
            }),
            200,
            headers: {
              'content-type': ['application/json'],
            },
          );
        };

        await reportRepo.refreshReport(
          sessionId: 'sess_1',
          checkpointId: 'chk_step1',
          movementId: 'M1',
        );

        final slot = await db.reportPhotosDao.getPhotoBySlot(
          'rep_1',
          'draft_survey',
        );
        expect(slot!.uploadStatus, 'pending');
        expect(slot.localFilePath, testPhotoFile.path); // Not overwritten!
        expect(slot.remoteUrl, isNull);
        expect(
          testPhotoFile.existsSync(),
          true,
        ); // Physical file never deleted!
      },
    );

    test(
      'F2. clean photo slot merges remote URL and sets status to synced',
      () async {
        responseHandler = (options) async {
          return ResponseBody.fromString(
            jsonEncode({
              'success': true,
              'message': 'OK',
              'data': {
                'id': 'rep_1',
                'session_checkpoint_id': 'chk_step1',
                'movement_id': 'M1',
                'status': 'in_progress',
                'values': {},
                'photos': [
                  {
                    'id': 'server_photo_remote_1',
                    'field_key': 'barge_manifest',
                    'photo_url':
                        'https://s3.example.com/photos/barge_manifest.jpg',
                    'caption': 'Manifest Remote',
                  },
                ],
              },
            }),
            200,
            headers: {
              'content-type': ['application/json'],
            },
          );
        };

        await reportRepo.refreshReport(
          sessionId: 'sess_1',
          checkpointId: 'chk_step1',
          movementId: 'M1',
        );

        final slot = await db.reportPhotosDao.getPhotoBySlot(
          'rep_1',
          'barge_manifest',
        );
        expect(slot, isNotNull);
        expect(
          slot!.remoteUrl,
          'https://s3.example.com/photos/barge_manifest.jpg',
        );
        expect(slot.uploadStatus, 'synced');
        expect(slot.caption, 'Manifest Remote');
      },
    );

    test(
      'F3. retake race: user retook Photo B while Photo A response arrives or refresh occurs',
      () async {
        final photoBFile = File('${tempDir.path}/photo_b.jpg');
        await photoBFile.writeAsBytes([5, 6, 7, 8]);

        // User retook: local slot now holds Photo B
        await db.reportPhotosDao.upsertPhoto(
          ReportPhotosTableCompanion(
            id: const Value('photo_B_id'),
            reportId: const Value('rep_1'),
            fieldKey: const Value('survey'),
            localFilePath: Value(photoBFile.path),
            uploadStatus: const Value('pending'),
          ),
        );

        // Server refresh returns Photo A metadata
        responseHandler = (options) async {
          return ResponseBody.fromString(
            jsonEncode({
              'success': true,
              'message': 'OK',
              'data': {
                'id': 'rep_1',
                'session_checkpoint_id': 'chk_step1',
                'movement_id': 'M1',
                'status': 'in_progress',
                'values': {},
                'photos': [
                  {
                    'id': 'photo_A_server_id',
                    'field_key': 'survey',
                    'photo_url': 'https://s3.example.com/photo_a.jpg',
                  },
                ],
              },
            }),
            200,
            headers: {
              'content-type': ['application/json'],
            },
          );
        };

        await reportRepo.refreshReport(
          sessionId: 'sess_1',
          checkpointId: 'chk_step1',
          movementId: 'M1',
        );

        final slot = await db.reportPhotosDao.getPhotoBySlot('rep_1', 'survey');
        expect(slot!.id, 'photo_B_id');
        expect(slot.localFilePath, photoBFile.path); // Photo B protected!
        expect(slot.uploadStatus, 'pending');
        expect(photoBFile.existsSync(), true);
      },
    );
  });

  group('F1b. FAILED UPLOAD_PHOTO Protection', () {
    setUp(() async {
      await db.movementsDao.insertMovement(
        const MovementsTableCompanion(
          id: Value('M1'),
          originCheckpointId: Value('chk_step1'),
          movementName: Value('TK 01'),
          movementType: Value('TONGKANG'),
          sequence: Value(1),
          status: Value('in_progress'),
          isPendingSync: Value(false),
        ),
      );

      await db.reportsDao.insertReport(
        const ReportsTableCompanion(
          id: Value('rep_photo_fail_1'),
          sessionCheckpointId: Value('chk_step1'),
          movementId: Value('M1'),
          status: Value('in_progress'),
          isPendingSync: Value(false),
          isPendingCompletion: Value(false),
        ),
      );
    });

    test(
      'F1b. FAILED UPLOAD_PHOTO preserves local photo slot and file',
      () async {
        await db.reportPhotosDao.upsertPhoto(
          const ReportPhotosTableCompanion(
            id: Value('photo_failed_upload_1'),
            reportId: Value('rep_photo_fail_1'),
            fieldKey: Value('draft_survey'),
            localFilePath: Value('/tmp/test_failed_photo.jpg'),
            uploadStatus: Value('pending'),
          ),
        );

        await db.outboxOperationsDao.insertOperation(
          OutboxOperationsTableCompanion(
            id: const Value('op_upload_failed_1'),
            operationType: const Value('UPLOAD_PHOTO'),
            entityType: const Value('report_photo'),
            entityId: const Value('photo_failed_upload_1'),
            endpointPath: const Value('/photos/photo_failed_upload_1'),
            httpMethod: const Value('POST'),
            payloadJson: const Value('{"field_key":"draft_survey"}'),
            idempotencyKey: const Value('idem_upload_failed_1'),
            status: const Value('FAILED'),
            createdAt: Value(DateTime.now().toUtc().toIso8601String()),
            updatedAt: Value(DateTime.now().toUtc().toIso8601String()),
          ),
        );

        responseHandler = (options) async {
          return ResponseBody.fromString(
            jsonEncode({
              'success': true,
              'message': 'OK',
              'data': {
                'id': 'rep_photo_fail_1',
                'session_checkpoint_id': 'chk_step1',
                'movement_id': 'M1',
                'status': 'in_progress',
                'values': {},
                'photos': [
                  {
                    'id': 'server_old_photo_id',
                    'field_key': 'draft_survey',
                    'photo_url':
                        'https://s3.example.com/photos/old_draft_survey.jpg',
                    'caption': 'Old Server Photo',
                  },
                ],
              },
            }),
            200,
            headers: {
              'content-type': ['application/json'],
            },
          );
        };

        await reportRepo.refreshReport(
          sessionId: 'sess_1',
          checkpointId: 'chk_step1',
          movementId: 'M1',
        );

        final slot = await db.reportPhotosDao.getPhotoBySlot(
          'rep_photo_fail_1',
          'draft_survey',
        );
        expect(
          slot!.id,
          'photo_failed_upload_1',
        ); // Original local ID preserved!
        expect(
          slot.localFilePath,
          '/tmp/test_failed_photo.jpg',
        ); // Local file path preserved!
        expect(slot.uploadStatus, 'pending'); // Status NOT changed to synced!
        expect(slot.remoteUrl, isNull); // Server URL NOT applied!
      },
    );
  });

  group('G. Concurrency (Sync + Refresh)', () {
    test(
      'G1. refresh and sync outbox operate concurrently on same report without deadlock or corruption',
      () async {
        await db.movementsDao.insertMovement(
          const MovementsTableCompanion(
            id: Value('M1'),
            originCheckpointId: Value('chk_step1'),
            movementName: Value('TK 01'),
            movementType: Value('TONGKANG'),
            sequence: Value(1),
            status: Value('in_progress'),
            isPendingSync: Value(false),
          ),
        );

        await db.reportsDao.insertReport(
          const ReportsTableCompanion(
            id: Value('rep_conc'),
            sessionCheckpointId: Value('chk_step1'),
            movementId: Value('M1'),
            status: Value('in_progress'),
            notes: Value('Initial Notes'),
            isPendingSync: Value(true),
            isPendingCompletion: Value(false),
          ),
        );

        // Outbox row for sync
        await db.outboxOperationsDao.insertOperation(
          OutboxOperationsTableCompanion(
            id: const Value('op_sync_draft'),
            operationType: const Value('SAVE_REPORT_DRAFT'),
            entityType: const Value('report'),
            entityId: const Value('rep_conc'),
            endpointPath: const Value(
              '/sessions/sess_1/checkpoints/chk_step1/movements/M1/report',
            ),
            httpMethod: const Value('POST'),
            payloadJson: const Value('{"notes": "Synced Notes"}'),
            idempotencyKey: const Value('idem_sync_1'),
            status: const Value('PENDING'),
            createdAt: Value(DateTime.now().toUtc().toIso8601String()),
            updatedAt: Value(DateTime.now().toUtc().toIso8601String()),
          ),
        );

        responseHandler = (options) async {
          if (options.method == 'POST') {
            // HTTP response for sync
            return ResponseBody.fromString(
              jsonEncode({'success': true, 'message': 'Draft saved'}),
              200,
              headers: {
                'content-type': ['application/json'],
              },
            );
          } else {
            // HTTP response for GET refresh
            return ResponseBody.fromString(
              jsonEncode({
                'success': true,
                'message': 'OK',
                'data': {
                  'id': 'rep_conc',
                  'session_checkpoint_id': 'chk_step1',
                  'movement_id': 'M1',
                  'status': 'in_progress',
                  'notes': 'Synced Notes',
                  'values': {'seal_no': 'SL-CONC'},
                  'photos': [],
                },
              }),
              200,
              headers: {
                'content-type': ['application/json'],
              },
            );
          }
        };

        final processor = OutboxProcessor(db: db, apiClient: apiClient);

        // Run sync and refresh concurrently!
        await Future.wait([
          processor.processOutbox(),
          reportRepo.refreshReport(
            sessionId: 'sess_1',
            checkpointId: 'chk_step1',
            movementId: 'M1',
          ),
        ]);

        final rep = await db.reportsDao.getReportById('rep_conc');
        expect(rep, isNotNull);
        expect(rep!.status, 'in_progress');

        final op = await db.outboxOperationsDao.getOperationById(
          'op_sync_draft',
        );
        expect(op!.status, 'SUCCESS');
      },
    );
  });

  group('H. Network and API Failure Handling', () {
    test('H1. API timeout leaves DB completely unchanged', () async {
      responseHandler = (options) async {
        throw DioException(
          requestOptions: options,
          type: DioExceptionType.connectionTimeout,
          error: 'Connection timed out',
        );
      };

      expect(
        () => assignmentRepo.refreshAssignments(),
        throwsA(
          isA<ApiException>().having(
            (e) => e.isNetworkError,
            'isNetworkError',
            true,
          ),
        ),
      );

      // DB remains completely intact
      final sess = await db.shippingSessionsDao.getSessionById('sess_1');
      expect(sess, isNotNull);
      expect(sess!.cargoName, 'Batubara');
    });

    test(
      'H2. HTTP 401 leaves DB unchanged and propagates auth exception',
      () async {
        responseHandler = (options) async {
          return ResponseBody.fromString(
            jsonEncode({'message': 'Unauthenticated.'}),
            401,
            headers: {
              'content-type': ['application/json'],
            },
          );
        };

        expect(
          () => assignmentRepo.refreshAssignments(),
          throwsA(
            isA<ApiException>().having((e) => e.statusCode, 'statusCode', 401),
          ),
        );

        final sess = await db.shippingSessionsDao.getSessionById('sess_1');
        expect(sess, isNotNull);
      },
    );

    test('H3. HTTP 429 rate limit leaves DB unchanged', () async {
      responseHandler = (options) async {
        return ResponseBody.fromString(
          jsonEncode({'message': 'Too Many Requests'}),
          429,
          headers: {
            'content-type': ['application/json'],
            'retry-after': ['60'],
          },
        );
      };

      expect(
        () => assignmentRepo.refreshAssignments(),
        throwsA(
          isA<ApiException>().having((e) => e.statusCode, 'statusCode', 429),
        ),
      );

      final sess = await db.shippingSessionsDao.getSessionById('sess_1');
      expect(sess, isNotNull);
    });

    test('H4. HTTP 500 server error leaves DB unchanged', () async {
      responseHandler = (options) async {
        return ResponseBody.fromString(
          jsonEncode({'message': 'Internal Server Error'}),
          500,
          headers: {
            'content-type': ['application/json'],
          },
        );
      };

      expect(
        () => assignmentRepo.refreshAssignments(),
        throwsA(
          isA<ApiException>().having((e) => e.statusCode, 'statusCode', 500),
        ),
      );

      final sess = await db.shippingSessionsDao.getSessionById('sess_1');
      expect(sess, isNotNull);
    });
  });
}
