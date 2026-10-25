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
import 'package:gtd_mobile_app/core/sync/sync_engine.dart';
import 'package:gtd_mobile_app/features/assignments/data/repositories/offline_movement_repository.dart';
import 'package:gtd_mobile_app/features/reports/data/repositories/offline_report_repository.dart';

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
  late OutboxProcessor outboxProcessor;
  late SyncEngine syncEngine;
  late OfflineMovementRepository movementRepo;
  late OfflineReportRepository reportRepo;
  late Future<ResponseBody> Function(RequestOptions options) httpHandler;

  setUp(() {
    dio = Dio(BaseOptions(baseUrl: ApiClient.defaultBaseUrl));
    dio.httpClientAdapter = MockHttpHandlerAdapter((options) async {
      return httpHandler(options);
    });
    apiClient = ApiClient(dio: dio, initialToken: 'test_token');
    db = AppDatabase(
      NativeDatabase.memory(
        setup: (raw) => raw.execute('PRAGMA foreign_keys = ON;'),
      ),
    );
    outboxProcessor = OutboxProcessor(db: db, apiClient: apiClient);
    syncEngine = SyncEngine(
      db: db,
      outboxProcessor: outboxProcessor,
      apiClient: apiClient,
    );
    movementRepo = OfflineMovementRepository(db, apiClient: apiClient);
    reportRepo = OfflineReportRepository(db, apiClient: apiClient);
  });

  tearDown(() async {
    syncEngine.dispose();
    await db.close();
  });

  group('Phase 5L.4 — Offline-First Movement, Report & Photo Synchronization', () {
    test(
      '1. Complete linear pipeline: Movement -> Report -> Photo synchronization with strict dependency order',
      () async {
        final now = DateTime.now().toUtc().toIso8601String();
        await db.shippingSessionsDao.upsertSession(
          ShippingSessionsTableCompanion(
            id: const Value('sess_sync_01'),
            assignmentNo: const Value('TRK-SYNC-01'),
            cargoName: const Value('Excavator CAT 320'),
            totalQuantity: const Value(1.0),
            unit: const Value('Unit'),
            status: const Value('in_transit'),
            customerName: const Value('Test Customer'),
            syncedAt: Value(now),
          ),
        );

        await db.sessionCheckpointsDao.upsertCheckpoint(
          SessionCheckpointsTableCompanion(
            id: const Value('chk_step1'),
            shippingSessionId: const Value('sess_sync_01'),
            sequence: const Value(1),
            name: const Value('Kapal'),
            status: const Value('completed'),
            templateSnapshot: const Value('{}'),
            syncedAt: Value(now),
          ),
        );

        await db.sessionCheckpointsDao.upsertCheckpoint(
          SessionCheckpointsTableCompanion(
            id: const Value('chk_step3'),
            shippingSessionId: const Value('sess_sync_01'),
            sequence: const Value(3),
            name: const Value('Pelabuhan'),
            status: const Value('in_progress'),
            templateSnapshot: const Value('{}'),
            syncedAt: Value(now),
          ),
        );

        await db.movementsDao.upsertMovement(
          MovementsTableCompanion(
            id: const Value('mov_parent_tongkang'),
            originCheckpointId: const Value('chk_step1'),
            movementName: const Value('TK Prima 01'),
            movementType: const Value('TONGKANG'),
            sequence: const Value(1),
            status: const Value('completed'),
            isPendingSync: const Value(false),
            syncedAt: Value(now),
          ),
        );

        final executedCalls = <String>[];

        final tempDir = Directory.systemTemp.createTempSync('photo_test_');
        final tempPhotoFile = File('${tempDir.path}/test_truck.jpg');
        tempPhotoFile.writeAsBytesSync([1, 2, 3, 4, 5]);

        httpHandler = (options) async {
          executedCalls.add('${options.method} ${options.path}');

          if (options.method == 'POST' &&
              options.path.contains('/movements') &&
              !options.path.contains('/report')) {
            return ResponseBody.fromString(
              jsonEncode({
                'success': true,
                'message': 'Movement created.',
                'data': {
                  'id': 'mov_truck_01',
                  'movement_name': 'Dump Truck 01',
                  'status': 'in_progress',
                },
              }),
              201,
              headers: {
                'content-type': ['application/json'],
              },
            );
          }

          if (options.method == 'POST' && options.path.endsWith('/report')) {
            return ResponseBody.fromString(
              jsonEncode({
                'success': true,
                'message': 'Report saved.',
                'data': {'id': 'rep_01', 'status': 'in_progress'},
              }),
              200,
              headers: {
                'content-type': ['application/json'],
              },
            );
          }

          if (options.method == 'POST' && options.path.endsWith('/photos')) {
            return ResponseBody.fromString(
              jsonEncode({
                'success': true,
                'message': 'Photo uploaded.',
                'data': {
                  'id': 'photo_server_01',
                  'photo_url':
                      'http://server.local/storage/photos/test_truck.jpg',
                },
              }),
              201,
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

        // 1. Register physical movement (Truck in Step 3)
        final truck = await movementRepo.createMovement(
          id: 'mov_truck_01',
          sessionId: 'sess_sync_01',
          sequence: 3,
          checkpointId: 'chk_step3',
          movementName: 'Dump Truck 01',
          movementType: 'TRUCK',
          parentMovementId: 'mov_parent_tongkang',
        );

        expect(truck.isPendingSync, isTrue);

        final initialReport = await db.reportsDao
            .getReportForCheckpointAndMovement('chk_step3', truck.id);
        expect(initialReport, isNotNull);

        // 2. Save report draft on the newly created truck
        await reportRepo.saveReportDraft(
          sessionId: 'sess_sync_01',
          checkpointId: 'chk_step3',
          movementId: truck.id,
          reportId: initialReport!.id,
          fieldValues: {'license_plate': 'B 1234 GTD'},
        );

        // 3. Queue photo upload
        await reportRepo.savePhotoMetadata(
          sessionId: 'sess_sync_01',
          checkpointId: 'chk_step3',
          movementId: truck.id,
          reportId: initialReport.id,
          fieldKey: 'foto_truk_depan',
          localFilePath: tempPhotoFile.path,
        );

        final pendingBeforeSync = await db.outboxOperationsDao
            .getPendingOperations();
        expect(pendingBeforeSync.length, 3);

        // 4. Trigger SyncEngine
        final syncResult = await syncEngine.syncNow();

        expect(syncResult.success, isTrue);
        expect(syncResult.successCount, 3);
        expect(syncResult.failedCount, 0);

        // Invariant: Strict dependency execution order
        expect(executedCalls.length, 3);
        expect(executedCalls[0], contains('/movements'));
        expect(executedCalls[1], contains('/report'));
        expect(executedCalls[2], contains('/photos'));

        // Invariant: Drift SQLite reconciliation
        final reconciledMovement = await db.movementsDao.getMovementById(
          truck.id,
        );
        expect(reconciledMovement!.isPendingSync, isFalse);

        final reconciledReport = await db.reportsDao.getReportById(
          initialReport.id,
        );
        expect(reconciledReport!.isPendingSync, isFalse);

        final photos = await db.reportPhotosDao.getPhotosForReport(
          initialReport.id,
        );
        expect(photos.length, 1);
        expect(photos[0].uploadStatus, 'synced');
        expect(
          photos[0].remoteUrl,
          'http://server.local/storage/photos/test_truck.jpg',
        );

        final pendingAfterSync = await db.outboxOperationsDao
            .getPendingOperations();
        expect(pendingAfterSync, isEmpty);

        tempDir.deleteSync(recursive: true);
      },
    );

    test(
      '2. Offline Resilience: mutations remain stored in Drift and PENDING when network is unavailable',
      () async {
        final now = DateTime.now().toUtc().toIso8601String();
        await db.shippingSessionsDao.upsertSession(
          ShippingSessionsTableCompanion(
            id: const Value('sess_offline'),
            assignmentNo: const Value('TRK-OFFLINE'),
            cargoName: const Value('Coal'),
            totalQuantity: const Value(500.0),
            unit: const Value('MT'),
            status: const Value('in_transit'),
            customerName: const Value('Offline Client'),
            syncedAt: Value(now),
          ),
        );

        await db.sessionCheckpointsDao.upsertCheckpoint(
          SessionCheckpointsTableCompanion(
            id: const Value('chk_off_1'),
            shippingSessionId: const Value('sess_offline'),
            sequence: const Value(1),
            name: const Value('Kapal'),
            status: const Value('in_progress'),
            templateSnapshot: const Value('{}'),
            syncedAt: Value(now),
          ),
        );

        httpHandler = (options) async {
          throw DioException(
            requestOptions: options,
            error: 'Connection refused',
            type: DioExceptionType.connectionError,
          );
        };

        final tongkang = await movementRepo.createMovement(
          id: 'mov_offline_01',
          sessionId: 'sess_offline',
          sequence: 1,
          checkpointId: 'chk_off_1',
          movementName: 'TK Offline 01',
          movementType: 'TONGKANG',
        );

        expect(tongkang.isPendingSync, isTrue);

        final syncResult = await syncEngine.syncNow();
        expect(syncResult.success, isFalse);

        final localMovement = await db.movementsDao.getMovementById(
          tongkang.id,
        );
        expect(localMovement, isNotNull);
        expect(localMovement!.movementName, 'TK Offline 01');
        expect(localMovement.isPendingSync, isTrue);

        final pending = await db.outboxOperationsDao.getPendingOperations();
        expect(pending.length, 1);
        expect(pending[0].status, 'PENDING');
        expect(pending[0].retryCount, 1);
      },
    );

    test(
      '3. Error Matrix: HTTP 403 permanent authorization failure is marked FAILED without local data loss',
      () async {
        final now = DateTime.now().toUtc().toIso8601String();
        await db.shippingSessionsDao.upsertSession(
          ShippingSessionsTableCompanion(
            id: const Value('sess_403'),
            assignmentNo: const Value('TRK-403'),
            cargoName: const Value('Coal'),
            totalQuantity: const Value(500.0),
            unit: const Value('MT'),
            status: const Value('in_transit'),
            customerName: const Value('Customer'),
            syncedAt: Value(now),
          ),
        );

        await db.sessionCheckpointsDao.upsertCheckpoint(
          SessionCheckpointsTableCompanion(
            id: const Value('chk_403'),
            shippingSessionId: const Value('sess_403'),
            sequence: const Value(1),
            name: const Value('Kapal'),
            status: const Value('in_progress'),
            templateSnapshot: const Value('{}'),
            syncedAt: Value(now),
          ),
        );

        httpHandler = (options) async {
          return ResponseBody.fromString(
            jsonEncode({
              'success': false,
              'message':
                  'Anda bukan petugas PIC yang ditugaskan pada tahap ini.',
              'error_code': 'FORBIDDEN',
            }),
            403,
            headers: {
              'content-type': ['application/json'],
            },
          );
        };

        final mov = await movementRepo.createMovement(
          id: 'mov_unauth_01',
          sessionId: 'sess_403',
          sequence: 1,
          checkpointId: 'chk_403',
          movementName: 'Unauthorized Tongkang',
          movementType: 'TONGKANG',
        );

        final syncResult = await syncEngine.syncNow();
        expect(syncResult.success, isFalse);
        expect(syncResult.failedCount, 1);

        final op = await db.outboxOperationsDao.getOperationById(
          (await db.outboxOperationsDao.getAllOperations()).first.id,
        );
        expect(op!.status, 'FAILED');
        expect(op.lastErrorCode, 'FORBIDDEN');

        final localMov = await db.movementsDao.getMovementById(mov.id);
        expect(localMov, isNotNull);
      },
    );
  });
}
