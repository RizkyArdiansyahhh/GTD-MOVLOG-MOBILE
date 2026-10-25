import 'dart:convert';
import 'package:dio/dio.dart';
import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gtd_mobile_app/core/database/app_database.dart';
import 'package:gtd_mobile_app/core/database/database_provider.dart';
import 'package:gtd_mobile_app/core/network/api_client.dart';
import 'package:gtd_mobile_app/core/network/api_exception.dart';
import 'package:gtd_mobile_app/core/sync/sync_providers.dart';
import 'package:gtd_mobile_app/features/assignments/data/repositories/offline_assignment_repository.dart';
import 'package:gtd_mobile_app/features/assignments/presentation/providers/assignment_providers.dart';
import 'package:gtd_mobile_app/features/auth/data/repositories/mock_auth_repository.dart';
import 'package:gtd_mobile_app/features/auth/presentation/providers/auth_providers.dart';

class MockHttpHandlerAdapter implements HttpClientAdapter {
  MockHttpHandlerAdapter(this.handler);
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
  late Dio dio;
  late ApiClient apiClient;
  late AppDatabase db;
  late OfflineAssignmentRepository repository;
  late Future<ResponseBody> Function(RequestOptions options) httpHandler;

  setUp(() {
    dio = Dio(BaseOptions(baseUrl: ApiClient.defaultBaseUrl));
    dio.httpClientAdapter = MockHttpHandlerAdapter((options) async {
      return httpHandler(options);
    });
    apiClient = ApiClient(dio: dio, initialToken: 'test_sanctum_token');
    db = AppDatabase(
      NativeDatabase.memory(
        setup: (raw) => raw.execute('PRAGMA foreign_keys = ON;'),
      ),
    );
    repository = OfflineAssignmentRepository(db, apiClient: apiClient);
  });

  tearDown(() async {
    await db.close();
  });

  group('Phase 5L.3 — Live Assignment Pull & Drift Persistence', () {
    test(
      '1. refreshAssignments pulls sessions, checkpoints, and movements from API and writes to Drift',
      () async {
        httpHandler = (options) async {
          expect(options.headers['Authorization'], 'Bearer test_sanctum_token');

          if (options.path == '/sessions') {
            return ResponseBody.fromString(
              jsonEncode({
                'success': true,
                'message': 'Sessions retrieved successfully.',
                'data': [
                  {
                    'id': 'sess_01',
                    'assignment_no': 'TRK-2024-001',
                    'cargo_name': 'Batubara Prima',
                    'total_quantity': 50000,
                    'unit': 'MT',
                    'origin': 'Pelabuhan Merak',
                    'destination': 'Site Balikpapan',
                    'status': 'in_transit',
                  },
                ],
                'meta': {'current_page': 1, 'last_page': 1, 'total': 1},
              }),
              200,
              headers: {
                'content-type': ['application/json'],
              },
            );
          }

          if (options.path == '/sessions/sess_01') {
            return ResponseBody.fromString(
              jsonEncode({
                'success': true,
                'message': 'Session details retrieved.',
                'data': {
                  'id': 'sess_01',
                  'assignment_no': 'TRK-2024-001',
                  'cargo_name': 'Batubara Prima',
                  'total_quantity': 50000,
                  'unit': 'MT',
                  'origin': 'Pelabuhan Merak',
                  'destination': 'Site Balikpapan',
                  'status': 'in_transit',
                  'checkpoints': [
                    {
                      'id': 'chk_01',
                      'sequence': 1,
                      'name': 'Kapal',
                      'status': 'completed',
                      'pic': {
                        'id': 'pic_01',
                        'name': 'Budi Santoso',
                        'email': 'budi@lms.local',
                      },
                    },
                    {
                      'id': 'chk_02',
                      'sequence': 2,
                      'name': 'Tongkang',
                      'status': 'in_progress',
                      'pic': {
                        'id': 'pic_01',
                        'name': 'Budi Santoso',
                        'email': 'budi@lms.local',
                      },
                    },
                  ],
                },
              }),
              200,
              headers: {
                'content-type': ['application/json'],
              },
            );
          }

          if (options.path ==
              '/sessions/sess_01/checkpoints/chk_01/movements') {
            return ResponseBody.fromString(
              jsonEncode({
                'success': true,
                'data': [
                  {
                    'id': 'mov_m1',
                    'session_checkpoint_id': 'chk_01',
                    'parent_movement_id': null,
                    'movement_name': 'TB Trans Power 01',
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
          }

          if (options.path ==
              '/sessions/sess_01/checkpoints/chk_02/movements') {
            return ResponseBody.fromString(
              jsonEncode({'success': true, 'data': []}),
              200,
              headers: {
                'content-type': ['application/json'],
              },
            );
          }

          throw ApiException(
            statusCode: 404,
            message: 'Not found: ${options.path}',
          );
        };

        // Execute pull
        await repository.refreshAssignments();

        // 1. Verify Drift Sessions
        final session = await db.shippingSessionsDao.getSessionById('sess_01');
        expect(session, isNotNull);
        expect(session!.assignmentNo, 'TRK-2024-001');
        expect(session.cargoName, 'Batubara Prima');
        expect(session.totalQuantity, 50000.0);

        // 2. Verify Drift Checkpoints
        final checkpoints = await db.sessionCheckpointsDao
            .getCheckpointsForSession('sess_01');
        expect(checkpoints.length, 2);
        expect(checkpoints[0].id, 'chk_01');
        expect(checkpoints[0].status, 'completed');
        expect(checkpoints[1].id, 'chk_02');
        expect(checkpoints[1].status, 'in_progress');

        // 3. Verify Drift Movements
        final movements = await db.movementsDao.getMovementsByOriginCheckpoint(
          'chk_01',
        );
        expect(movements.length, 1);
        expect(movements[0].id, 'mov_m1');
        expect(movements[0].movementName, 'TB Trans Power 01');
        expect(movements[0].movementType, 'TONGKANG');
        expect(movements[0].isPendingSync, isFalse);

        // 4. Verify Domain mapping through getAssignments()
        final assignments = await repository.getAssignments();
        expect(assignments.length, 1);
        expect(assignments[0].id, 'sess_01');
        expect(assignments[0].activities.length, 2);
      },
    );

    test(
      '2. Parent/child movement lineage is strictly preserved during pull',
      () async {
        httpHandler = (options) async {
          if (options.path == '/sessions/s_lineage') {
            return ResponseBody.fromString(
              jsonEncode({
                'success': true,
                'data': {
                  'id': 's_lineage',
                  'assignment_no': 'TRK-LINEAGE',
                  'cargo_name': 'Batubara',
                  'total_quantity': 1000,
                  'unit': 'MT',
                  'status': 'in_progress',
                  'checkpoints': [
                    {
                      'id': 'c_step1',
                      'sequence': 1,
                      'name': 'Kapal',
                      'status': 'completed',
                    },
                    {
                      'id': 'c_step3',
                      'sequence': 3,
                      'name': 'Pelabuhan',
                      'status': 'in_progress',
                    },
                  ],
                },
              }),
              200,
              headers: {
                'content-type': ['application/json'],
              },
            );
          }

          if (options.path ==
              '/sessions/s_lineage/checkpoints/c_step1/movements') {
            return ResponseBody.fromString(
              jsonEncode({
                'success': true,
                'data': [
                  {
                    'id': 'm1_parent',
                    'session_checkpoint_id': 'c_step1',
                    'parent_movement_id': null,
                    'movement_name': 'Tongkang Utama',
                    'movement_type': 'TONGKANG',
                  },
                ],
              }),
              200,
              headers: {
                'content-type': ['application/json'],
              },
            );
          }

          if (options.path ==
              '/sessions/s_lineage/checkpoints/c_step3/movements') {
            return ResponseBody.fromString(
              jsonEncode({
                'success': true,
                'data': [
                  {
                    'id': 'm2_child',
                    'session_checkpoint_id': 'c_step3',
                    'parent_movement_id': 'm1_parent',
                    'movement_name': 'Dump Truck 01',
                    'movement_type': 'TRUCK',
                  },
                ],
              }),
              200,
              headers: {
                'content-type': ['application/json'],
              },
            );
          }

          throw ApiException(
            statusCode: 404,
            message: 'Not found: ${options.path}',
          );
        };

        await repository.refreshAssignmentById('s_lineage');

        final m1 = await db.movementsDao.getMovementById('m1_parent');
        final m2 = await db.movementsDao.getMovementById('m2_child');

        expect(m1, isNotNull);
        expect(m1!.parentMovementId, isNull);
        expect(m2, isNotNull);
        expect(m2!.parentMovementId, 'm1_parent');
      },
    );

    test(
      '3. Repeated pull is idempotent and updates records without duplicates',
      () async {
        var callCount = 0;
        httpHandler = (options) async {
          callCount++;
          return ResponseBody.fromString(
            jsonEncode({
              'success': true,
              'data': {
                'id': 's_idem',
                'assignment_no': 'TRK-IDEM',
                'cargo_name': callCount == 1
                    ? 'Batubara A'
                    : 'Batubara A (Updated)',
                'total_quantity': 5000,
                'unit': 'MT',
                'status': 'in_progress',
                'checkpoints': [
                  {
                    'id': 'c_idem',
                    'sequence': 1,
                    'name': 'Kapal',
                    'status': callCount == 1 ? 'in_progress' : 'completed',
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

        // First pull
        await repository.refreshAssignmentById('s_idem');
        var sessions = await db.shippingSessionsDao.getAllSessions();
        expect(sessions.length, 1);
        expect(sessions[0].cargoName, 'Batubara A');

        // Second pull
        await repository.refreshAssignmentById('s_idem');
        sessions = await db.shippingSessionsDao.getAllSessions();
        expect(sessions.length, 1); // No duplicate rows created
        expect(sessions[0].cargoName, 'Batubara A (Updated)');

        final chk = await db.sessionCheckpointsDao.getCheckpointById('c_idem');
        expect(chk?.status, 'completed');
      },
    );

    test(
      '4. Offline fallback: API network failure does NOT erase cached Drift data',
      () async {
        // Pre-populate Drift cache
        await db.shippingSessionsDao.upsertSession(
          const ShippingSessionsTableCompanion(
            id: Value('cached_session'),
            assignmentNo: Value('CACHED-001'),
            cargoName: Value('Cached Cargo'),
            totalQuantity: Value(100.0),
            unit: Value('Unit'),
            status: Value('in_transit'),
            customerName: Value('Offline Customer'),
          ),
        );

        // Network goes down (offline)
        httpHandler = (options) async {
          throw DioException(
            requestOptions: options,
            error: 'No internet connection',
            type: DioExceptionType.connectionError,
          );
        };

        final container = ProviderContainer(
          overrides: [
            appDatabaseProvider.overrideWithValue(db),
            apiClientProvider.overrideWithValue(apiClient),
            authRepositoryProvider.overrideWithValue(MockAuthRepository()),
          ],
        );
        addTearDown(container.dispose);

        // Read through assignmentListProvider
        final assignments = await container.read(assignmentListProvider.future);

        // Invariant: Cached Drift data is served seamlessly
        expect(assignments.length, 1);
        expect(assignments[0].id, 'cached_session');
        expect(assignments[0].assignmentNumber, 'CACHED-001');
      },
    );
  });
}
