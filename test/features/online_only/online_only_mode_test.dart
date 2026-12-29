import 'dart:async';
import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gtd_mobile_app/core/constants/error_constants.dart';
import 'package:gtd_mobile_app/core/database/app_database.dart';
import 'package:gtd_mobile_app/core/database/database_provider.dart';
import 'package:gtd_mobile_app/core/network/api_client.dart';
import 'package:gtd_mobile_app/core/network/api_exception.dart';
import 'package:gtd_mobile_app/core/sync/sync_providers.dart';
import 'package:gtd_mobile_app/core/theme/app_theme.dart';
import 'package:gtd_mobile_app/features/assignments/data/repositories/online_assignment_repository.dart';
import 'package:gtd_mobile_app/features/assignments/data/repositories/online_movement_repository.dart';
import 'package:gtd_mobile_app/features/assignments/presentation/providers/assignment_providers.dart';
import 'package:gtd_mobile_app/features/assignments/presentation/providers/movement_providers.dart';
import 'package:gtd_mobile_app/features/assignments/presentation/screens/assignment_list_screen.dart';
import 'package:gtd_mobile_app/features/reports/data/repositories/online_report_repository.dart';
import 'package:gtd_mobile_app/features/reports/domain/entities/activity_report.dart';
import 'package:gtd_mobile_app/features/reports/presentation/providers/report_providers.dart';
import 'package:gtd_mobile_app/shared/widgets/gtd_error_state.dart';

class _ScriptedHttpAdapter implements HttpClientAdapter {
  _ScriptedHttpAdapter(this.handler);

  Future<ResponseBody> Function(RequestOptions options) handler;

  @override
  void close({bool force = false}) {}

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) {
    return handler(options);
  }
}

ResponseBody _jsonResponse(Map<String, dynamic> body, [int statusCode = 200]) {
  return ResponseBody.fromString(
    jsonEncode(body),
    statusCode,
    headers: {
      'content-type': ['application/json'],
    },
  );
}

void main() {
  group('Online-Only Architecture Mode Verification', () {
    late _ScriptedHttpAdapter adapter;
    late Dio dio;
    late ApiClient apiClient;
    late AppDatabase staleDb;

    setUp(() async {
      adapter = _ScriptedHttpAdapter((options) async {
        return _jsonResponse({'success': true, 'data': []});
      });
      dio = Dio(BaseOptions(baseUrl: 'http://127.0.0.1:8080/api/v1'))
        ..httpClientAdapter = adapter;
      apiClient = ApiClient(dio: dio, initialToken: 'test-token');
      staleDb = AppDatabase(NativeDatabase.memory());

      // Seed stale SQLite rows that MUST be ignored in Online-Only Mode
      await staleDb.shippingSessionsDao.insertSession(
        const ShippingSessionsTableCompanion(
          id: Value('stale_sqlite_sess'),
          assignmentNo: Value('STALE-999'),
          cargoName: Value('Stale Coal'),
          totalQuantity: Value(9999.0),
          unit: Value('MT'),
          status: Value('in_progress'),
          customerName: Value('Stale Cache Corp'),
        ),
      );
      await staleDb.sessionCheckpointsDao.insertCheckpoint(
        const SessionCheckpointsTableCompanion(
          id: Value('stale_chk_1'),
          shippingSessionId: Value('stale_sqlite_sess'),
          sequence: Value(1),
          name: Value('Stale Stage'),
          status: Value('pending'),
          templateSnapshot: Value('{"fields": []}'),
        ),
      );
      await staleDb.movementsDao.insertMovement(
        const MovementsTableCompanion(
          id: Value('stale_mov_1'),
          originCheckpointId: Value('stale_chk_1'),
          movementName: Value('Stale Tongkang'),
          movementType: Value('TONGKANG'),
          sequence: Value(1),
          status: Value('pending'),
        ),
      );
    });

    tearDown(() async {
      await staleDb.close();
    });

    test(
      '1 & 7. Backend movement status update appears immediately on mobile refresh without reading stale SQLite',
      () async {
        String serverMovementStatus = 'in_progress';
        adapter.handler = (options) async {
          expect(
            options.path,
            '/sessions/sess_live_1/checkpoints/chk_1/movements',
          );
          return _jsonResponse({
            'success': true,
            'message': 'OK',
            'data': [
              {
                'id': 'mov_live_1',
                'session_checkpoint_id': 'chk_1',
                'movement_name': 'TB. Kalimantan Jaya',
                'movement_type': 'TONGKANG',
                'sequence': 1,
                'status': serverMovementStatus,
              },
            ],
          });
        };

        final container = ProviderContainer(
          overrides: [
            appDatabaseProvider.overrideWithValue(staleDb),
            apiClientProvider.overrideWithValue(apiClient),
          ],
        );
        addTearDown(container.dispose);

        final key = (
          sessionId: 'sess_live_1',
          sequence: 1,
          checkpointId: 'chk_1',
        );

        final initialMovements = await container.read(
          checkpointMovementsProvider(key).future,
        );
        expect(initialMovements, hasLength(1));
        expect(initialMovements.single.id, 'mov_live_1');
        expect(initialMovements.single.status, 'in_progress');
        expect(
          initialMovements.any((m) => m.id == 'stale_mov_1'),
          isFalse,
        );

        // Backend transitions movement status to completed
        serverMovementStatus = 'completed';
        container.invalidate(checkpointMovementsProvider(key));

        final refreshedMovements = await container.read(
          checkpointMovementsProvider(key).future,
        );
        expect(refreshedMovements.single.status, 'completed');
      },
    );

    test(
      '2 & 7. Backend session update is reflected after mobile refresh and never reads stale SQLite',
      () async {
        String serverCargo = 'Excavator CAT 320';
        String serverStatus = 'in_progress';

        adapter.handler = (options) async {
          if (options.path == '/sessions') {
            return _jsonResponse({
              'success': true,
              'message': 'OK',
              'data': [
                {
                  'id': 'sess_live_1',
                  'assignment_no': 'TRK-2024-001',
                  'cargo_name': serverCargo,
                  'total_quantity': 2,
                  'unit': 'Unit',
                  'origin': 'Balikpapan',
                  'destination': 'Samarinda',
                  'status': serverStatus,
                },
              ],
              'meta': {'current_page': 1, 'last_page': 1, 'total': 1},
            });
          }
          return _jsonResponse({'success': true, 'data': []});
        };

        final container = ProviderContainer(
          overrides: [
            appDatabaseProvider.overrideWithValue(staleDb),
            apiClientProvider.overrideWithValue(apiClient),
          ],
        );
        addTearDown(container.dispose);

        final initial = await container.read(assignmentListProvider.future);
        expect(initial, hasLength(1));
        expect(initial.single.assignmentNumber, 'TRK-2024-001');
        expect(initial.single.cargoName, 'Excavator CAT 320');
        expect(
          initial.any((a) => a.assignmentNumber == 'STALE-999'),
          isFalse,
        );

        // Backend mutates session cargo and status
        serverCargo = 'Excavator CAT 320 (Updated)';
        serverStatus = 'completed';
        container.invalidate(assignmentListProvider);

        final refreshed = await container.read(assignmentListProvider.future);
        expect(refreshed.single.cargoName, 'Excavator CAT 320 (Updated)');
        expect(refreshed.single.status, 'completed');
      },
    );

    test(
      '3 & 8. Report submit calls API directly (draft + complete) without queueing outbox or starting background sync',
      () async {
        final calledEndpoints = <String>[];
        String reportStatus = 'in_progress';

        adapter.handler = (options) async {
          calledEndpoints.add('${options.method} ${options.path}');
          if (options.path.endsWith('/report') && options.method == 'POST') {
            return _jsonResponse({
              'success': true,
              'message': 'Saved',
              'data': {'id': 'rep_1', 'status': 'in_progress', 'version': 2},
            }, 201);
          }
          if (options.path.endsWith('/report/complete') &&
              options.method == 'POST') {
            reportStatus = 'completed';
            return _jsonResponse({
              'success': true,
              'message': 'Completed',
              'data': {'id': 'rep_1', 'status': 'completed', 'version': 3},
            });
          }
          if (options.path.endsWith('/report') && options.method == 'GET') {
            return _jsonResponse({
              'success': true,
              'message': 'OK',
              'data': {
                'id': 'rep_1',
                'status': reportStatus,
                'version': 3,
                'values': {'seal_no': 'SL-100'},
                'photos': [],
              },
            });
          }
          return _jsonResponse({'success': true, 'data': {}});
        };

        final container = ProviderContainer(
          overrides: [
            appDatabaseProvider.overrideWithValue(staleDb),
            apiClientProvider.overrideWithValue(apiClient),
          ],
        );
        addTearDown(container.dispose);

        expect(kOnlineOnlyMode, isTrue);
        final syncEngine = container.read(syncEngineProvider);
        expect(syncEngine.enabled, isFalse);

        final repo = container.read(reportRepositoryProvider);
        expect(repo, isA<OnlineReportRepository>());

        final ok = await container
            .read(reportSubmissionNotifierProvider.notifier)
            .submitReport(
              const ActivityReport(
                assignmentId: 'sess_live_1',
                activityId: 'mov_live_1',
                activityTitle: 'Laporan',
                assignmentNumber: 'TRK-2024-001',
                location: 'Samarinda',
                reportDate: '2026-12-05',
                checkpointId: 'chk_1',
                movementId: 'mov_live_1',
                reportId: 'rep_1',
                fieldValues: {'seal_no': 'SL-100'},
                notes: 'Semua aman',
              ),
            );

        expect(ok, isTrue);
        expect(
          calledEndpoints,
          contains(
            'POST /sessions/sess_live_1/checkpoints/chk_1/movements/mov_live_1/report',
          ),
        );
        expect(
          calledEndpoints,
          contains(
            'POST /sessions/sess_live_1/checkpoints/chk_1/movements/mov_live_1/report/complete',
          ),
        );

        final latest = await (repo as OnlineReportRepository)
            .getReportByCheckpointAndMovement(
              'chk_1',
              'mov_live_1',
              sessionId: 'sess_live_1',
            );
        expect(latest?.status, 'completed');

        // Guarantee ZERO outbox operations were enqueued
        final outboxOps = await staleDb.outboxOperationsDao.getAllOperations();
        expect(outboxOps, isEmpty);
      },
    );

    testWidgets(
      '4, 5 & 6. Failed/offline API request displays connection/error UI (never stale cache) and loads live data after retry',
      (WidgetTester tester) async {
        int scenario = 0; // 0: offline, 1: 500 server error, 2: online success
        adapter.handler = (options) async {
          if (scenario == 0) {
            throw DioException(
              requestOptions: options,
              type: DioExceptionType.connectionError,
              message: 'Connection refused',
            );
          }
          if (scenario == 1) {
            return _jsonResponse(
              {'success': false, 'message': 'Internal Server Error'},
              500,
            );
          }
          return _jsonResponse({
            'success': true,
            'message': 'OK',
            'data': [
              {
                'id': 'sess_live_recovered',
                'assignment_no': 'TRK-LIVE-OK',
                'cargo_name': 'Kargo Live Recovery',
                'total_quantity': 500,
                'unit': 'MT',
                'destination': 'Balikpapan',
                'status': 'in_progress',
              },
            ],
            'meta': {'current_page': 1, 'last_page': 1, 'total': 1},
          });
        };

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              appDatabaseProvider.overrideWithValue(staleDb),
              apiClientProvider.overrideWithValue(apiClient),
            ],
            child: MaterialApp(
              theme: AppTheme.lightTheme,
              home: const AssignmentListScreen(),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // 1. Offline -> connection required error UI, NO stale SQLite row
        expect(find.byType(GtdErrorState), findsOneWidget);
        expect(
          find.text(ErrorConstants.connectionRefusedTitle),
          findsOneWidget,
        );
        expect(find.text('STALE-999'), findsNothing);

        // 2. Server 500 -> server error UI, NO stale SQLite row
        scenario = 1;
        await tester.tap(find.text('Try Again'));
        await tester.pumpAndSettle();

        expect(find.byType(GtdErrorState), findsOneWidget);
        expect(find.text(ErrorConstants.serverErrorTitle), findsOneWidget);
        expect(find.text('STALE-999'), findsNothing);

        // 3. Internet & backend recover -> user taps Retry -> latest live data loaded
        scenario = 2;
        await tester.tap(find.text('Try Again'));
        await tester.pumpAndSettle();

        expect(find.text('TRK-LIVE-OK'), findsOneWidget);
        expect(find.text('STALE-999'), findsNothing);
      },
    );

    test('8b. Online repositories never write to or enqueue outbox on movement create', () async {
      adapter.handler = (options) async {
        expect(options.method, 'POST');
        expect(
          options.path,
          '/sessions/sess_live_1/checkpoints/chk_1/movements',
        );
        return _jsonResponse({
          'success': true,
          'message': 'Created',
          'data': {
            'id': 'mov_created_1',
            'session_checkpoint_id': 'chk_1',
            'movement_name': 'Tongkang Baru Online',
            'movement_type': 'TONGKANG',
            'sequence': 1,
            'status': 'in_progress',
          },
        }, 201);
      };

      final container = ProviderContainer(
        overrides: [
          appDatabaseProvider.overrideWithValue(staleDb),
          apiClientProvider.overrideWithValue(apiClient),
        ],
      );
      addTearDown(container.dispose);

      final movRepo = container.read(movementRepositoryProvider);
      expect(movRepo, isA<OnlineMovementRepository>());

      final created = await movRepo.createMovement(
        id: 'mov_created_1',
        sessionId: 'sess_live_1',
        checkpointId: 'chk_1',
        movementName: 'Tongkang Baru Online',
        movementType: 'TONGKANG',
        sequence: 1,
      );

      expect(created.id, 'mov_created_1');
      expect(created.isPendingSync, isFalse);
      expect(
        await staleDb.movementsDao.getMovementById('mov_created_1'),
        isNull,
      );
      expect(
        await staleDb.outboxOperationsDao.getAllOperations(),
        isEmpty,
      );
    });

    test('AssignmentRepository provider resolves to OnlineAssignmentRepository', () {
      final container = ProviderContainer(
        overrides: [apiClientProvider.overrideWithValue(apiClient)],
      );
      addTearDown(container.dispose);

      expect(
        container.read(assignmentRepositoryProvider),
        isA<OnlineAssignmentRepository>(),
      );
    });

    test(
      'Section 2: Dropped response retry reuses exact same UUIDv4 X-Idempotency-Key & event_at without duplicating',
      () async {
        final sentHeaders = <String>[];
        final sentEventAts = <String>[];
        bool failFirstAttempt = true;

        final uuidOrUlid = RegExp(
          r'^([0-9a-f]{8}-[0-9a-f]{4}-[1-5][0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}|[0-7][0-9a-hjkmnp-tv-z]{25})$',
          caseSensitive: false,
        );

        adapter.handler = (options) async {
          final key = options.headers['X-Idempotency-Key']?.toString() ?? '';
          sentHeaders.add(key);
          final dataMap = options.data is Map
              ? Map<String, dynamic>.from(options.data as Map)
              : <String, dynamic>{};
          if (dataMap['event_at'] != null) {
            sentEventAts.add(dataMap['event_at'].toString());
          }

          if (failFirstAttempt) {
            failFirstAttempt = false;
            throw DioException(
              requestOptions: options,
              type: DioExceptionType.receiveTimeout,
              message: 'Receive timeout after server write',
            );
          }

          return _jsonResponse({
            'success': true,
            'message': 'OK',
            'data': {
              'log': {'id': 'dp_1', 'quantity': 125.0},
              'total_quantity': 125.0,
            },
          }, 201);
        };

        final repo = OnlineReportRepository(apiClient);

        // First attempt times out after server may have committed
        await expectLater(
          () => repo.recordDischargeProgress(
            sessionId: 'sess_1',
            checkpointId: 'chk_1',
            movementId: 'mov_1',
            quantity: 125.0,
            notes: '[Excavator 1] Palka 1',
          ),
          throwsA(isA<ApiException>()),
        );

        // Retry with same input -> MUST send identical UUIDv4/ULID X-Idempotency-Key and event_at
        await repo.recordDischargeProgress(
          sessionId: 'sess_1',
          checkpointId: 'chk_1',
          movementId: 'mov_1',
          quantity: 125.0,
          notes: '[Excavator 1] Palka 1',
        );

        expect(sentHeaders, hasLength(2));
        expect(sentHeaders[0], matches(uuidOrUlid));
        expect(sentHeaders[1], sentHeaders[0]);
        expect(sentEventAts[1], sentEventAts[0]);

        // Subsequent distinct legitimate submission after success MUST get a fresh key
        await repo.recordDischargeProgress(
          sessionId: 'sess_1',
          checkpointId: 'chk_1',
          movementId: 'mov_1',
          quantity: 125.0,
          notes: '[Excavator 1] Palka 1',
        );
        expect(sentHeaders, hasLength(3));
        expect(sentHeaders[2], matches(uuidOrUlid));
        expect(sentHeaders[2], isNot(equals(sentHeaders[1])));
      },
    );

    test(
      'Section 2b: Create movement and checkpoint completion preserve idempotency key on transient failure',
      () async {
        final movKeys = <String>[];
        final movIds = <String>[];
        final chkKeys = <String>[];
        bool failMov = true;
        bool failChk = true;

        adapter.handler = (options) async {
          final key = options.headers['X-Idempotency-Key']?.toString() ?? '';
          if (options.path.contains('/movements')) {
            movKeys.add(key);
            final body = Map<String, dynamic>.from(options.data as Map);
            movIds.add(body['id'].toString());
            if (failMov) {
              failMov = false;
              throw DioException(
                requestOptions: options,
                type: DioExceptionType.connectionError,
                message: 'Connection reset',
              );
            }
            return _jsonResponse({
              'success': true,
              'message': 'Created',
              'data': {
                'id': body['id'],
                'session_checkpoint_id': 'chk_1',
                'movement_name': 'TB. Safe Retry',
                'movement_type': 'TONGKANG',
                'sequence': 1,
                'status': 'in_progress',
              },
            }, 201);
          }

          chkKeys.add(key);
          if (failChk) {
            failChk = false;
            return _jsonResponse({'success': false, 'message': '502'}, 502);
          }
          return _jsonResponse({'success': true, 'message': 'Completed', 'data': {}});
        };

        final movRepo = OnlineMovementRepository(apiClient);
        await expectLater(
          () => movRepo.createMovement(
            id: '',
            sessionId: 'sess_1',
            checkpointId: 'chk_1',
            movementName: 'TB. Safe Retry',
            movementType: 'TONGKANG',
          ),
          throwsA(isA<ApiException>()),
        );
        final created = await movRepo.createMovement(
          id: '',
          sessionId: 'sess_1',
          checkpointId: 'chk_1',
          movementName: 'TB. Safe Retry',
          movementType: 'TONGKANG',
        );
        expect(movKeys[1], movKeys[0]);
        expect(movIds[1], movIds[0]);
        expect(created.id, movIds[0]);

        final asgRepo = OnlineAssignmentRepository(apiClient);
        await expectLater(
          () => asgRepo.requestCheckpointCompletion(
            sessionId: 'sess_1',
            checkpointId: 'chk_1',
          ),
          throwsA(isA<ApiException>()),
        );
        await asgRepo.requestCheckpointCompletion(
          sessionId: 'sess_1',
          checkpointId: 'chk_1',
        );
        expect(chkKeys[1], chkKeys[0]);
      },
    );
  });
}
