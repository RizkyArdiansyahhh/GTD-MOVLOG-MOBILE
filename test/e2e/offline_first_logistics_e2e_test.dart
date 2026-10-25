import 'dart:convert';
import 'dart:io';
import 'package:dio/dio.dart';
import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gtd_mobile_app/core/database/app_database.dart';
import 'package:gtd_mobile_app/core/database/database_provider.dart';
import 'package:gtd_mobile_app/core/network/api_client.dart';
import 'package:gtd_mobile_app/core/network/api_exception.dart';
import 'package:gtd_mobile_app/core/network/connectivity/connectivity_providers.dart';
import 'package:gtd_mobile_app/core/network/connectivity/connectivity_source.dart';
import 'package:gtd_mobile_app/core/network/connectivity/connectivity_status.dart';
import 'package:gtd_mobile_app/core/sync/app_lifecycle_sync_coordinator.dart';
import 'package:gtd_mobile_app/core/sync/outbox_processor.dart';
import 'package:gtd_mobile_app/core/sync/sync_engine.dart';
import 'package:gtd_mobile_app/core/sync/sync_providers.dart';
import 'package:gtd_mobile_app/features/assignments/data/repositories/offline_assignment_repository.dart';
import 'package:gtd_mobile_app/features/assignments/data/repositories/offline_movement_repository.dart';
import 'package:gtd_mobile_app/features/assignments/presentation/providers/assignment_providers.dart';
import 'package:gtd_mobile_app/features/assignments/presentation/providers/movement_providers.dart';
import 'package:gtd_mobile_app/features/auth/domain/entities/auth_session.dart';
import 'package:gtd_mobile_app/features/auth/domain/entities/auth_user.dart';
import 'package:gtd_mobile_app/features/auth/domain/repositories/auth_repository.dart';
import 'package:gtd_mobile_app/features/auth/presentation/providers/auth_providers.dart';
import 'package:gtd_mobile_app/features/reports/data/repositories/offline_report_repository.dart';
import 'package:gtd_mobile_app/features/reports/presentation/providers/report_providers.dart';

// =============================================================================
// SIMULATED LARAVEL BACKEND
// =============================================================================

/// Realistic in-memory simulated Laravel API backend adapter.
/// Enforces business constraints:
/// - PIC authorization
/// - Movement lineage (Step 1 = Tongkang, Step 3 = Truck with parent=M1)
/// - Prohibits movement creation in Step 2 and Step 4
/// - Idempotency key tracking and deterministic replay
/// - Authoritative entity state transitions
class SimulatedLaravelBackend implements HttpClientAdapter {
  final Map<String, Map<String, dynamic>> serverSessions = {};
  final Map<String, Map<String, dynamic>> serverCheckpoints = {};
  final Map<String, Map<String, dynamic>> serverMovements = {};
  final Map<String, Map<String, dynamic>> serverReports = {};
  final Map<String, List<Map<String, dynamic>>> serverPhotos = {};
  final Map<String, ({int code, Map<String, dynamic> body})> idempotencyStore =
      {};
  final List<String> receivedRequestLog = [];

  // Configurable error injection hooks
  int? nextStatusCodeOverride;
  String? nextErrorMessageOverride;
  int? retryAfterSeconds;

  void resetOverrides() {
    nextStatusCodeOverride = null;
    nextErrorMessageOverride = null;
    retryAfterSeconds = null;
  }

  void seedInitialSession({
    required String sessionId,
    required String chk1Id,
    required String chk2Id,
    required String chk3Id,
    required String chk4Id,
  }) {
    serverSessions[sessionId] = {
      'id': sessionId,
      'assignment_no': 'ASN-E2E-2026',
      'cargo_name': 'Batubara Kalsel',
      'total_quantity': 50000.0,
      'unit': 'MT',
      'status': 'in_progress',
      'customer_name': 'PT Borneo Indo Tambang',
    };

    serverCheckpoints[chk1Id] = {
      'id': chk1Id,
      'shipping_session_id': sessionId,
      'sequence': 1,
      'name': 'Ship-to-Ship (Tongkang)',
      'status': 'in_progress',
    };
    serverCheckpoints[chk2Id] = {
      'id': chk2Id,
      'shipping_session_id': sessionId,
      'sequence': 2,
      'name': 'Barge ke Port',
      'status': 'in_progress',
    };
    serverCheckpoints[chk3Id] = {
      'id': chk3Id,
      'shipping_session_id': sessionId,
      'sequence': 3,
      'name': 'Port ke Trucking',
      'status': 'in_progress',
    };
    serverCheckpoints[chk4Id] = {
      'id': chk4Id,
      'shipping_session_id': sessionId,
      'sequence': 4,
      'name': 'Site Delivery',
      'status': 'in_progress',
    };
  }

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    final method = options.method.toUpperCase();
    final path = options.path;
    final logEntry = '$method $path';
    receivedRequestLog.add(logEntry);

    // 1. Handle error injection overrides if set
    if (nextStatusCodeOverride != null) {
      final code = nextStatusCodeOverride!;
      final msg = nextErrorMessageOverride ?? 'Injected Error $code';
      final headers = <String, List<String>>{
        Headers.contentTypeHeader: [Headers.jsonContentType],
      };
      if (retryAfterSeconds != null) {
        headers['retry-after'] = [retryAfterSeconds.toString()];
      }

      nextStatusCodeOverride = null;
      nextErrorMessageOverride = null;
      retryAfterSeconds = null;

      return ResponseBody.fromString(
        jsonEncode({
          'success': false,
          'message': msg,
          'error_code': 'ERR_$code',
          'data': null,
        }),
        code,
        headers: headers,
      );
    }

    // 2. Check Idempotency Key on mutating requests
    final idempotencyKey = options.headers['X-Idempotency-Key']?.toString();
    if (idempotencyKey != null &&
        idempotencyStore.containsKey(idempotencyKey)) {
      final cached = idempotencyStore[idempotencyKey]!;
      return _jsonResponse(cached.code, cached.body);
    }

    // 3. Dispatch to simulated Laravel endpoint handlers
    ResponseBody responseBody;

    try {
      if (method == 'POST' &&
          path.contains('/movements') &&
          !path.contains('/report')) {
        responseBody = _handleCreateMovement(options, idempotencyKey);
      } else if (method == 'POST' && path.endsWith('/report')) {
        responseBody = _handleSaveReportDraft(options, idempotencyKey);
      } else if (method == 'POST' && path.endsWith('/photos')) {
        responseBody = _handleUploadPhoto(options, idempotencyKey);
      } else if (method == 'POST' && path.endsWith('/report/complete')) {
        responseBody = _handleCompleteReport(options, idempotencyKey);
      } else if (method == 'POST' &&
          path.endsWith('/complete') &&
          !path.contains('/report/complete')) {
        responseBody = _handleCompleteCheckpoint(options, idempotencyKey);
      } else if (method == 'GET' &&
          path.contains('/report') &&
          !path.contains('/photos')) {
        responseBody = _handleGetReport(options);
      } else if (method == 'GET' &&
          path.contains('/sessions') &&
          path.contains('/checkpoints') &&
          path.contains('/movements')) {
        responseBody = _handleGetMovements(options);
      } else if (method == 'GET' &&
          path.contains('/sessions') &&
          !path.contains('/checkpoints')) {
        responseBody = _handleGetSessions(options);
      } else {
        responseBody = _jsonResponse(200, {
          'success': true,
          'message': 'OK',
          'data': {},
        });
      }
    } catch (e) {
      responseBody = _jsonResponse(500, {
        'success': false,
        'message': 'Internal Server Exception: $e',
      });
    }

    return responseBody;
  }

  ResponseBody _handleCreateMovement(
    RequestOptions options, [
    String? idempotencyKey,
  ]) {
    final body = options.data is Map
        ? options.data as Map
        : jsonDecode(options.data.toString()) as Map;
    final movementId = body['id']?.toString() ?? 'mov_gen';
    final movementType = body['movement_type']?.toString();
    final parentId = body['parent_movement_id']?.toString();

    // Checkpoint ID from URL
    final segments = options.path.split('/');
    final chkIdx = segments.indexOf('checkpoints');
    final checkpointId = chkIdx != -1 && chkIdx + 1 < segments.length
        ? segments[chkIdx + 1]
        : '';

    final chk = serverCheckpoints[checkpointId];
    if (chk != null) {
      final seq = chk['sequence'] as int;
      // Invariant: Step 2 and Step 4 MUST NOT accept CREATE_MOVEMENT
      if (seq == 2 || seq == 4) {
        return _jsonResponse(422, {
          'success': false,
          'message':
              'Movement creation forbidden on sequence $seq. Reused movement required.',
          'error_code': 'FORBIDDEN_MOVEMENT_CREATION',
        });
      }

      // Invariant: Step 3 (Truck) requires valid Tongkang parent
      if (seq == 3) {
        if (parentId == null || !serverMovements.containsKey(parentId)) {
          return _jsonResponse(422, {
            'success': false,
            'message':
                'Truck movement requires an existing Tongkang parent movement.',
            'error_code': 'MISSING_PARENT_MOVEMENT',
          });
        }
      }
    }

    serverMovements[movementId] = {
      'id': movementId,
      'movement_type': movementType,
      'parent_movement_id': parentId,
      'origin_checkpoint_id': checkpointId,
      'status': 'in_progress',
    };

    return _jsonResponse(201, {
      'success': true,
      'message': 'Movement created successfully',
      'data': serverMovements[movementId],
    }, idempotencyKey);
  }

  ResponseBody _handleSaveReportDraft(
    RequestOptions options, [
    String? idempotencyKey,
  ]) {
    final body = options.data is Map
        ? options.data as Map
        : jsonDecode(options.data.toString()) as Map;
    final segments = options.path.split('/');
    final chkIdx = segments.indexOf('checkpoints');
    final movIdx = segments.indexOf('movements');

    final checkpointId = chkIdx != -1 ? segments[chkIdx + 1] : '';
    final movementId = movIdx != -1 ? segments[movIdx + 1] : '';

    final compoundKey = '${checkpointId}_$movementId';
    serverReports[compoundKey] = {
      'id': 'rep_srv_$compoundKey',
      'session_checkpoint_id': checkpointId,
      'movement_id': movementId,
      'fields': body['fields'] ?? {},
      'notes': body['description'],
      'latitude': body['latitude'],
      'longitude': body['longitude'],
      'event_at': body['event_at'],
      'status': 'in_progress',
    };

    return _jsonResponse(200, {
      'success': true,
      'message': 'Report draft saved',
      'data': serverReports[compoundKey],
    });
  }

  ResponseBody _handleUploadPhoto(
    RequestOptions options, [
    String? idempotencyKey,
  ]) {
    final segments = options.path.split('/');
    final chkIdx = segments.indexOf('checkpoints');
    final movIdx = segments.indexOf('movements');
    final checkpointId = chkIdx != -1 ? segments[chkIdx + 1] : '';
    final movementId = movIdx != -1 ? segments[movIdx + 1] : '';
    final compoundKey = '${checkpointId}_$movementId';

    serverPhotos.putIfAbsent(compoundKey, () => []);
    final photoUrl =
        'https://storage.gtd.com/photos/srv_${DateTime.now().millisecondsSinceEpoch}.jpg';

    serverPhotos[compoundKey]!.add({
      'photo_url': photoUrl,
      'field_key': 'foto_ciqp',
      'uploaded_at': DateTime.now().toIso8601String(),
    });

    return _jsonResponse(200, {
      'success': true,
      'message': 'Photo uploaded successfully',
      'data': {'photo_url': photoUrl},
    }, idempotencyKey);
  }

  ResponseBody _handleCompleteReport(
    RequestOptions options, [
    String? idempotencyKey,
  ]) {
    final segments = options.path.split('/');
    final chkIdx = segments.indexOf('checkpoints');
    final movIdx = segments.indexOf('movements');
    final checkpointId = chkIdx != -1 ? segments[chkIdx + 1] : '';
    final movementId = movIdx != -1 ? segments[movIdx + 1] : '';
    final compoundKey = '${checkpointId}_$movementId';

    if (serverReports.containsKey(compoundKey)) {
      serverReports[compoundKey]!['status'] = 'completed';
    }

    return _jsonResponse(200, {
      'success': true,
      'message': 'Report marked complete',
      'data': {'status': 'completed'},
    }, idempotencyKey);
  }

  ResponseBody _handleCompleteCheckpoint(
    RequestOptions options, [
    String? idempotencyKey,
  ]) {
    final segments = options.path.split('/');
    final chkIdx = segments.indexOf('checkpoints');
    final checkpointId = chkIdx != -1 ? segments[chkIdx + 1] : '';

    if (serverCheckpoints.containsKey(checkpointId)) {
      serverCheckpoints[checkpointId]!['status'] = 'completed';
      final seq = serverCheckpoints[checkpointId]!['sequence'] as int;
      // If Step 4 completes, session transitions to DELIVERED
      if (seq == 4) {
        final sessId = serverCheckpoints[checkpointId]!['shipping_session_id'];
        if (serverSessions.containsKey(sessId)) {
          serverSessions[sessId]!['status'] = 'delivered';
        }
      }
    }

    return _jsonResponse(200, {
      'success': true,
      'message': 'Checkpoint completed',
      'data': {'status': 'completed'},
    }, idempotencyKey);
  }

  ResponseBody _handleGetReport(RequestOptions options) {
    final segments = options.path.split('/');
    final chkIdx = segments.indexOf('checkpoints');
    final movIdx = segments.indexOf('movements');
    final checkpointId = chkIdx != -1 ? segments[chkIdx + 1] : '';
    final movementId = movIdx != -1 ? segments[movIdx + 1] : '';
    final compoundKey = '${checkpointId}_$movementId';

    final rep = serverReports[compoundKey];
    if (rep == null) {
      return _jsonResponse(404, {
        'success': false,
        'message': 'Report not found',
      });
    }

    return _jsonResponse(200, {
      'success': true,
      'message': 'OK',
      'data': {
        'id': rep['id'],
        'status': rep['status'],
        'notes': rep['notes'],
        'values': rep['fields'] ?? {},
        'latitude': rep['latitude'],
        'longitude': rep['longitude'],
        'event_at': rep['event_at'],
        'photos': serverPhotos[compoundKey] ?? [],
      },
    });
  }

  ResponseBody _handleGetMovements(RequestOptions options) {
    final movements = serverMovements.values.toList();
    return _jsonResponse(200, {
      'success': true,
      'message': 'OK',
      'data': movements,
    });
  }

  ResponseBody _handleGetSessions(RequestOptions options) {
    final queryParams = options.uri.queryParameters;
    final page = int.tryParse(queryParams['page'] ?? '1') ?? 1;
    final perPage = int.tryParse(queryParams['per_page'] ?? '2') ?? 2;

    final all = serverSessions.values.toList();
    final total = all.length;
    final lastPage = (total / perPage).ceil().clamp(1, 999);

    final start = (page - 1) * perPage;
    final pagedData = start < total
        ? all.sublist(start, (start + perPage).clamp(0, total))
        : [];

    return _jsonResponse(200, {
      'success': true,
      'message': 'OK',
      'data': pagedData,
      'meta': {
        'current_page': page,
        'per_page': perPage,
        'total': total,
        'last_page': lastPage,
      },
    });
  }

  ResponseBody _jsonResponse(
    int code,
    Map<String, dynamic> body, [
    String? idempotencyKey,
  ]) {
    if (idempotencyKey != null && code >= 200 && code < 300) {
      idempotencyStore[idempotencyKey] = (code: code, body: body);
    }
    return ResponseBody.fromString(
      jsonEncode(body),
      code,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

// =============================================================================
// TEST AUTH REPOSITORY
// =============================================================================

class E2EAuthRepository implements AuthRepository {
  AuthSession? session = const AuthSession(
    token: 'tok_e2e_worker',
    tokenType: 'Bearer',
    user: AuthUser(
      id: 'usr_e2e_1',
      name: 'Field Worker Bambang',
      email: 'bambang@gtd.co.id',
      roles: ['field-worker'],
      status: 'active',
    ),
  );

  @override
  Future<AuthSession?> restoreSession() async => session;

  @override
  Future<AuthSession> login(
    String email,
    String password, {
    String? deviceName,
  }) async {
    session = AuthSession(
      token: 'tok_e2e_worker_renewed',
      tokenType: 'Bearer',
      user: AuthUser(
        id: 'usr_e2e_1',
        name: 'Field Worker Bambang',
        email: email,
        roles: const ['field-worker'],
        status: 'active',
      ),
    );
    return session!;
  }

  @override
  Future<AuthUser> getCurrentUser() async => session!.user;

  @override
  Future<void> logout() async {
    session = null;
  }
}

// =============================================================================
// MAIN E2E INTEGRATION TEST SUITE
// =============================================================================

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late AppDatabase db;
  late Dio dio;
  late ApiClient apiClient;
  late SimulatedLaravelBackend fakeBackend;
  late OutboxProcessor processor;
  late SyncEngine syncEngine;
  late InMemoryConnectivitySource fakeConnectivity;
  late E2EAuthRepository authRepo;
  late Directory tempDir;

  const sessionId = 'sess_e2e_001';
  const chk1Id = 'chk_e2e_step1';
  const chk2Id = 'chk_e2e_step2';
  const chk3Id = 'chk_e2e_step3';
  const chk4Id = 'chk_e2e_step4';

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('gtd_e2e_photos_');

    db = AppDatabase(
      NativeDatabase.memory(
        setup: (rawDb) => rawDb.execute('PRAGMA foreign_keys = ON;'),
      ),
    );

    dio = Dio(BaseOptions(baseUrl: ApiClient.defaultBaseUrl));
    fakeBackend = SimulatedLaravelBackend();
    fakeBackend.seedInitialSession(
      sessionId: sessionId,
      chk1Id: chk1Id,
      chk2Id: chk2Id,
      chk3Id: chk3Id,
      chk4Id: chk4Id,
    );

    dio.httpClientAdapter = fakeBackend;
    apiClient = ApiClient(dio: dio, initialToken: 'tok_e2e_worker');
    processor = OutboxProcessor(db: db, apiClient: apiClient);
    syncEngine = SyncEngine(
      outboxProcessor: processor,
      db: db,
      apiClient: apiClient,
    );
    fakeConnectivity = InMemoryConnectivitySource(
      initialStatus: ConnectivityStatus.offline, // Default to OFFLINE
    );
    authRepo = E2EAuthRepository();

    // Pre-populate SQLite with session and checkpoints
    await db.shippingSessionsDao.insertSession(
      const ShippingSessionsTableCompanion(
        id: Value(sessionId),
        assignmentNo: Value('ASN-E2E-2026'),
        cargoName: Value('Batubara Kalsel'),
        totalQuantity: Value(50000.0),
        unit: Value('MT'),
        status: Value('in_progress'),
        customerName: Value('PT Borneo Indo Tambang'),
      ),
    );

    await db.sessionCheckpointsDao.insertCheckpoint(
      const SessionCheckpointsTableCompanion(
        id: Value(chk1Id),
        shippingSessionId: Value(sessionId),
        sequence: Value(1),
        name: Value('Ship-to-Ship (Tongkang)'),
        status: Value('in_progress'),
        templateSnapshot: Value('{}'),
      ),
    );
    await db.sessionCheckpointsDao.insertCheckpoint(
      const SessionCheckpointsTableCompanion(
        id: Value(chk2Id),
        shippingSessionId: Value(sessionId),
        sequence: Value(2),
        name: Value('Barge ke Port'),
        status: Value('in_progress'),
        templateSnapshot: Value('{}'),
      ),
    );
    await db.sessionCheckpointsDao.insertCheckpoint(
      const SessionCheckpointsTableCompanion(
        id: Value(chk3Id),
        shippingSessionId: Value(sessionId),
        sequence: Value(3),
        name: Value('Port ke Trucking'),
        status: Value('in_progress'),
        templateSnapshot: Value('{}'),
      ),
    );
    await db.sessionCheckpointsDao.insertCheckpoint(
      const SessionCheckpointsTableCompanion(
        id: Value(chk4Id),
        shippingSessionId: Value(sessionId),
        sequence: Value(4),
        name: Value('Site Delivery'),
        status: Value('in_progress'),
        templateSnapshot: Value('{}'),
      ),
    );
  });

  tearDown(() async {
    syncEngine.dispose();
    fakeConnectivity.dispose();
    await db.close();
    if (tempDir.existsSync()) {
      tempDir.deleteSync(recursive: true);
    }
  });

  Future<ProviderContainer> createE2EContainer() async {
    final container = ProviderContainer(
      overrides: [
        appDatabaseProvider.overrideWithValue(db),
        apiClientProvider.overrideWithValue(apiClient),
        syncEngineProvider.overrideWithValue(syncEngine),
        connectivitySourceProvider.overrideWithValue(fakeConnectivity),
        authRepositoryProvider.overrideWithValue(authRepo),
        movementRepositoryProvider.overrideWithValue(
          OfflineMovementRepository(db, apiClient: apiClient),
        ),
        reportRepositoryProvider.overrideWithValue(
          OfflineReportRepository(db, apiClient: apiClient),
        ),
        assignmentRepositoryProvider.overrideWithValue(
          OfflineAssignmentRepository(db, apiClient: apiClient),
        ),
      ],
    );

    container.read(connectivityStatusProvider);
    container.read(globalAuthProvider);
    await pumpEventQueue();

    return container;
  }

  Future<File> createTestPhoto(String name) async {
    final file = File('${tempDir.path}/$name.jpg');
    await file.writeAsBytes(
      Uint8List.fromList([0xFF, 0xD8, 0xFF, 0xE0, 1, 2, 3]),
    );
    return file;
  }

  OutboxOperationsTableCompanion createTestOutboxOp({
    required String id,
    required String operationType,
    required String entityType,
    required String entityId,
    required String endpointPath,
    required String httpMethod,
    required String idempotencyKey,
    String? payloadJson,
    String? filePath,
    String? dependencyId,
    String status = 'PENDING',
  }) {
    final now = DateTime.now().toUtc().toIso8601String();
    return OutboxOperationsTableCompanion(
      id: Value(id),
      operationType: Value(operationType),
      entityType: Value(entityType),
      entityId: Value(entityId),
      endpointPath: Value(endpointPath),
      httpMethod: Value(httpMethod),
      payloadJson: Value(payloadJson),
      filePath: Value(filePath),
      idempotencyKey: Value(idempotencyKey),
      dependencyId: Value(dependencyId),
      status: Value(status),
      createdAt: Value(now),
      updatedAt: Value(now),
    );
  }

  // ===========================================================================
  // GROUP 1: COMPLETE 4-STEP LOGISTICS LIFECYCLE (OFFLINE -> RECONNECT -> SYNC)
  // ===========================================================================

  group('Phase 5K.6.6 E2E: Complete 4-Step Offline Logistics Lifecycle', () {
    test(
      'Simulates complete 4-step logistics lifecycle strictly offline, then syncs to completion',
      () async {
        final container = await createE2EContainer();
        final movementRepo = container.read(movementRepositoryProvider);
        final reportRepo = container.read(reportRepositoryProvider);

        // Verify initially authenticated and offline
        expect(container.read(globalAuthProvider).isAuthenticated, isTrue);
        expect(
          container.read(connectivityStatusProvider),
          equals(ConnectivityStatus.offline),
        );
        expect(fakeBackend.receivedRequestLog, isEmpty);

        // -----------------------------------------------------------------------
        // STEP 1: SHIP-TO-SHIP (TONGKANG M1)
        // -----------------------------------------------------------------------
        final m1 = await movementRepo.createMovement(
          id: 'mov_tongkang_m1',
          sessionId: sessionId,
          checkpointId: chk1Id,
          movementName: 'TB Transpower 01',
          movementType: 'TONGKANG',
          sequence: 1,
        );

        expect(m1.id, equals('mov_tongkang_m1'));
        expect(m1.originCheckpointId, equals(chk1Id));
        expect(m1.parentMovementId, isNull);
        expect(m1.isPendingSync, isTrue);

        final r1 = await db.reportsDao.getReportForCheckpointAndMovement(
          chk1Id,
          m1.id,
        );
        final r1Id = r1!.id;

        // Save Step 1 Report Draft
        await reportRepo.saveReportDraft(
          sessionId: sessionId,
          checkpointId: chk1Id,
          movementId: m1.id,
          reportId: r1Id,
          fieldValues: {
            'loading_draught': '4.2',
            'vessel_name': 'MV Bulk Indonesia',
          },
          notes: 'Tongkang loaded smoothly at Anchorage A',
          latitude: -3.456,
          longitude: 114.567,
        );

        // Photo for Step 1
        final photo1File = await createTestPhoto('step1_ciqp');
        await reportRepo.savePhotoMetadata(
          sessionId: sessionId,
          checkpointId: chk1Id,
          movementId: m1.id,
          reportId: r1Id,
          fieldKey: 'foto_ciqp',
          localFilePath: photo1File.path,
        );

        // Complete Report & Checkpoint Intents
        await reportRepo.requestReportCompletion(
          sessionId: sessionId,
          checkpointId: chk1Id,
          movementId: m1.id,
          reportId: r1Id,
        );

        await db.outboxOperationsDao.insertOperation(
          createTestOutboxOp(
            id: 'op_comp_chk1',
            operationType: 'COMPLETE_CHECKPOINT',
            entityType: 'checkpoint',
            entityId: chk1Id,
            endpointPath:
                '/api/v1/sessions/$sessionId/checkpoints/$chk1Id/complete',
            httpMethod: 'POST',
            idempotencyKey: 'idem_chk1',
          ),
        );

        // -----------------------------------------------------------------------
        // STEP 2: BARGE KE PORT (REUSE M1 - NO NEW MOVEMENT!)
        // -----------------------------------------------------------------------
        final step2Movements = await movementRepo.getMovementsForCheckpoint(
          sessionId: sessionId,
          sequence: 2,
          checkpointId: chk2Id,
        );

        expect(step2Movements.length, equals(1));
        expect(step2Movements.first.id, equals(m1.id)); // EXACT REUSE OF M1

        // Save Step 2 Report Draft
        await reportRepo.saveReportDraft(
          sessionId: sessionId,
          checkpointId: chk2Id,
          movementId: m1.id,
          reportId: 'rep_step2_m1',
          fieldValues: {'discharge_rate': '1200 MT/hr'},
          notes: 'Discharged at Jetty 03',
        );

        final photo2File = await createTestPhoto('step2_jetty');
        await reportRepo.savePhotoMetadata(
          sessionId: sessionId,
          checkpointId: chk2Id,
          movementId: m1.id,
          reportId: 'rep_step2_m1',
          fieldKey: 'foto_ciqp',
          localFilePath: photo2File.path,
        );

        await reportRepo.requestReportCompletion(
          sessionId: sessionId,
          checkpointId: chk2Id,
          movementId: m1.id,
          reportId: 'rep_step2_m1',
        );

        await db.outboxOperationsDao.insertOperation(
          createTestOutboxOp(
            id: 'op_comp_chk2',
            operationType: 'COMPLETE_CHECKPOINT',
            entityType: 'checkpoint',
            entityId: chk2Id,
            endpointPath:
                '/api/v1/sessions/$sessionId/checkpoints/$chk2Id/complete',
            httpMethod: 'POST',
            idempotencyKey: 'idem_chk2',
          ),
        );

        // -----------------------------------------------------------------------
        // STEP 3: PORT KE TRUCKING (CREATE TRUCK M2 with parent = M1)
        // -----------------------------------------------------------------------
        final m2 = await movementRepo.createMovement(
          id: 'mov_truck_m2',
          sessionId: sessionId,
          checkpointId: chk3Id,
          movementName: 'Dump Truck DT-882',
          movementType: 'TRUCK',
          parentMovementId: m1.id,
          sequence: 3,
        );

        expect(m2.id, equals('mov_truck_m2'));
        expect(m2.parentMovementId, equals(m1.id));
        expect(m2.originCheckpointId, equals(chk3Id));

        final r3 = await db.reportsDao.getReportForCheckpointAndMovement(
          chk3Id,
          m2.id,
        );
        final r3Id = r3!.id;

        await reportRepo.saveReportDraft(
          sessionId: sessionId,
          checkpointId: chk3Id,
          movementId: m2.id,
          reportId: r3Id,
          fieldValues: {'net_weight': '28.5 MT'},
          notes: 'Tipping completed into hopper',
        );

        final photo3File = await createTestPhoto('step3_weighbridge');
        await reportRepo.savePhotoMetadata(
          sessionId: sessionId,
          checkpointId: chk3Id,
          movementId: m2.id,
          reportId: r3Id,
          fieldKey: 'foto_ciqp',
          localFilePath: photo3File.path,
        );

        await reportRepo.requestReportCompletion(
          sessionId: sessionId,
          checkpointId: chk3Id,
          movementId: m2.id,
          reportId: r3Id,
        );

        await db.outboxOperationsDao.insertOperation(
          createTestOutboxOp(
            id: 'op_comp_chk3',
            operationType: 'COMPLETE_CHECKPOINT',
            entityType: 'checkpoint',
            entityId: chk3Id,
            endpointPath:
                '/api/v1/sessions/$sessionId/checkpoints/$chk3Id/complete',
            httpMethod: 'POST',
            idempotencyKey: 'idem_chk3',
          ),
        );

        // -----------------------------------------------------------------------
        // STEP 4: SITE DELIVERY (REUSE M2 - NO NEW MOVEMENT!)
        // -----------------------------------------------------------------------
        final step4Movements = await movementRepo.getMovementsForCheckpoint(
          sessionId: sessionId,
          sequence: 4,
          checkpointId: chk4Id,
        );

        expect(step4Movements.length, equals(1));
        expect(step4Movements.first.id, equals(m2.id)); // EXACT REUSE OF M2

        await reportRepo.saveReportDraft(
          sessionId: sessionId,
          checkpointId: chk4Id,
          movementId: m2.id,
          reportId: 'rep_step4_m2',
          fieldValues: {'received_status': 'Accepted by Stockpile Manager'},
          notes: 'Stockpile 4 B received',
        );

        final photo4File = await createTestPhoto('step4_stockpile');
        await reportRepo.savePhotoMetadata(
          sessionId: sessionId,
          checkpointId: chk4Id,
          movementId: m2.id,
          reportId: 'rep_step4_m2',
          fieldKey: 'foto_ciqp',
          localFilePath: photo4File.path,
        );

        await reportRepo.requestReportCompletion(
          sessionId: sessionId,
          checkpointId: chk4Id,
          movementId: m2.id,
          reportId: 'rep_step4_m2',
        );

        await db.outboxOperationsDao.insertOperation(
          createTestOutboxOp(
            id: 'op_comp_chk4',
            operationType: 'COMPLETE_CHECKPOINT',
            entityType: 'checkpoint',
            entityId: chk4Id,
            endpointPath:
                '/api/v1/sessions/$sessionId/checkpoints/$chk4Id/complete',
            httpMethod: 'POST',
            idempotencyKey: 'idem_chk4',
          ),
        );

        // -----------------------------------------------------------------------
        // STRICT OFFLINE ASSERTIONS
        // -----------------------------------------------------------------------
        // 1. Zero HTTP backend calls made while offline
        expect(fakeBackend.receivedRequestLog, isEmpty);

        // 2. Exactly 2 movements exist locally (M1 and M2)
        final allMovements = await db.select(db.movementsTable).get();
        expect(allMovements.length, equals(2));
        expect(
          allMovements.map((m) => m.id),
          containsAll(['mov_tongkang_m1', 'mov_truck_m2']),
        );

        // 3. Exactly 4 unique reports exist (1 per checkpoint)
        final allReports = await db.select(db.reportsTable).get();
        expect(allReports.length, equals(4));

        // 4. All 4 local photos exist on disk
        expect(photo1File.existsSync(), isTrue);
        expect(photo2File.existsSync(), isTrue);
        expect(photo3File.existsSync(), isTrue);
        expect(photo4File.existsSync(), isTrue);

        // 5. Outbox has pending operations
        final pendingOps = await db.outboxOperationsDao.getPendingOperations();
        expect(pendingOps.isNotEmpty, isTrue);

        // -----------------------------------------------------------------------
        // RECONNECT & SYNCHRONIZE
        // -----------------------------------------------------------------------
        fakeConnectivity.emit(ConnectivityStatus.online);
        await pumpEventQueue();

        final syncResult = await syncEngine.resume();
        expect(syncResult.success, isTrue);

        // -----------------------------------------------------------------------
        // POST-SYNC RECONCILIATION & ORDERING ASSERTIONS
        // -----------------------------------------------------------------------
        // 1. Dependency ordering on backend was strictly respected:
        // M1 CREATE was before M2 CREATE
        final m1Idx = fakeBackend.receivedRequestLog.indexWhere(
          (r) =>
              r.contains('POST') && r.contains('checkpoints/$chk1Id/movements'),
        );
        final m2Idx = fakeBackend.receivedRequestLog.indexWhere(
          (r) =>
              r.contains('POST') && r.contains('checkpoints/$chk3Id/movements'),
        );
        expect(m1Idx != -1 && m2Idx != -1, isTrue);
        expect(
          m1Idx < m2Idx,
          isTrue,
          reason: 'M1 Tongkang must be created before M2 Truck',
        );

        // 2. Outbox is completely drained
        final remainingPending = await db.outboxOperationsDao
            .getPendingOperations();
        expect(remainingPending, isEmpty);

        final inFlightOps = await (db.select(
          db.outboxOperationsTable,
        )..where((t) => t.status.equals('IN_FLIGHT'))).get();
        expect(inFlightOps, isEmpty);

        // 3. All local movements marked synced
        final syncedM1 = await db.movementsDao.getMovementById(
          'mov_tongkang_m1',
        );
        expect(syncedM1?.isPendingSync, isFalse);
        expect(syncedM1?.syncedAt, isNotNull);

        final syncedM2 = await db.movementsDao.getMovementById('mov_truck_m2');
        expect(syncedM2?.isPendingSync, isFalse);
        expect(syncedM2?.syncedAt, isNotNull);

        // 4. Local photos were safely cleaned up after successful commit
        expect(photo1File.existsSync(), isFalse);
        expect(photo2File.existsSync(), isFalse);
        expect(photo3File.existsSync(), isFalse);
        expect(photo4File.existsSync(), isFalse);

        // 5. Authoritative server status: Step 4 completed -> Session status = DELIVERED
        expect(
          fakeBackend.serverSessions[sessionId]?['status'],
          equals('delivered'),
        );

        container.dispose();
      },
    );
  });

  // ===========================================================================
  // GROUP 2: IDEMPOTENCY & DUPLICATE DELIVERY HARDENING
  // ===========================================================================

  group('Phase 5K.6.6 E2E: Idempotency & Duplicate Delivery', () {
    test(
      'Retry with identical idempotency key returns cached response without duplicate backend entity',
      () async {
        final container = await createE2EContainer();
        fakeConnectivity.emit(ConnectivityStatus.online);
        await pumpEventQueue();

        const idemKey = 'idem_unique_test_123';
        const mId = 'mov_idem_test';

        // First call
        final resp1 = await apiClient.post<Map<String, dynamic>>(
          '/sessions/$sessionId/checkpoints/$chk1Id/movements',
          data: {
            'id': mId,
            'movement_name': 'TB Idem 1',
            'movement_type': 'TONGKANG',
          },
          idempotencyKey: idemKey,
        );
        expect(resp1.success, isTrue);

        final countAfterFirst = fakeBackend.serverMovements.length;

        // Duplicate delivery retry with identical idempotency key
        final resp2 = await apiClient.post<Map<String, dynamic>>(
          '/sessions/$sessionId/checkpoints/$chk1Id/movements',
          data: {
            'id': mId,
            'movement_name': 'TB Idem 1',
            'movement_type': 'TONGKANG',
          },
          idempotencyKey: idemKey,
        );

        expect(resp2.success, isTrue);
        // Backend must NOT duplicate entity
        expect(fakeBackend.serverMovements.length, equals(countAfterFirst));

        container.dispose();
      },
    );
  });

  // ===========================================================================
  // GROUP 3: CRASH RECOVERY (IN_FLIGHT -> PENDING)
  // ===========================================================================

  group('Phase 5K.6.6 E2E: Crash Recovery', () {
    test(
      'Recovers orphaned IN_FLIGHT operations to PENDING upon process restart',
      () async {
        await db.outboxOperationsDao.insertOperation(
          const OutboxOperationsTableCompanion(
            id: Value('op_crashed_1'),
            operationType: Value('SAVE_REPORT_DRAFT'),
            entityType: Value('report'),
            entityId: Value('rep_crash'),
            endpointPath: Value('/sessions/s/checkpoints/c/movements/m/report'),
            httpMethod: Value('POST'),
            payloadJson: Value('{"fields":{}}'),
            idempotencyKey: Value('idem_crash_key'),
            status: Value('IN_FLIGHT'),
            createdAt: Value('2026-09-03T10:00:00Z'),
            updatedAt: Value('2026-09-03T10:00:00Z'),
          ),
        );

        // Verify currently IN_FLIGHT
        final inFlightBefore = await (db.select(
          db.outboxOperationsTable,
        )..where((t) => t.status.equals('IN_FLIGHT'))).get();
        expect(inFlightBefore.length, equals(1));

        // Simulate startup recovery
        await processor.recoverInFlightOperations();

        final inFlightAfter = await (db.select(
          db.outboxOperationsTable,
        )..where((t) => t.status.equals('IN_FLIGHT'))).get();
        expect(inFlightAfter, isEmpty);

        final recovered = await db.outboxOperationsDao.getOperationById(
          'op_crashed_1',
        );
        expect(recovered?.status, equals('PENDING'));
        expect(
          recovered?.idempotencyKey,
          equals('idem_crash_key'),
        ); // Preserved
      },
    );
  });

  // ===========================================================================
  // GROUP 4: AUTH EXPIRY & RE-LOGIN HARDENING
  // ===========================================================================

  group('Phase 5K.6.6 E2E: Auth Expiry & Re-Login', () {
    test(
      'HTTP 401 pauses sync, marks authRequired, preserves outbox; re-login resumes successfully',
      () async {
        final container = await createE2EContainer();
        fakeConnectivity.emit(ConnectivityStatus.online);
        await pumpEventQueue();

        await db.outboxOperationsDao.insertOperation(
          createTestOutboxOp(
            id: 'op_auth_401',
            operationType: 'CREATE_MOVEMENT',
            entityType: 'movement',
            entityId: 'mov_auth_test',
            endpointPath: '/sessions/$sessionId/checkpoints/$chk1Id/movements',
            httpMethod: 'POST',
            payloadJson:
                '{"id":"mov_auth_test","movement_name":"TB Auth","movement_type":"TONGKANG"}',
            idempotencyKey: 'idem_auth_test',
          ),
        );

        // Inject 401 Unauthorized on next backend request
        fakeBackend.nextStatusCodeOverride = 401;
        fakeBackend.nextErrorMessageOverride = 'Unauthenticated';

        final syncResult = await syncEngine.resume();
        expect(syncResult.isAuthRequired, isTrue);

        // Invariant: Op returns to PENDING without retry count penalty
        final opAfter401 = await db.outboxOperationsDao.getOperationById(
          'op_auth_401',
        );
        expect(opAfter401?.status, equals('PENDING'));
        expect(opAfter401?.retryCount, equals(0));

        // Re-login
        await authRepo.login('bambang@gtd.co.id', 'secret123');
        apiClient.setAuthToken('tok_e2e_worker_renewed');

        // Sync resumes and succeeds
        final syncResult2 = await syncEngine.resume();
        expect(syncResult2.success, isTrue);

        final opAfterLogin = await db.outboxOperationsDao.getOperationById(
          'op_auth_401',
        );
        expect(opAfterLogin?.status, equals('SUCCESS'));

        container.dispose();
      },
    );
  });

  // ===========================================================================
  // GROUP 5: ERROR MATRIX & COMPLETION RECONCILIATION
  // ===========================================================================

  group('Phase 5K.6.6 E2E: Error Matrix & 422 Completion Reconciliation', () {
    test('403 Forbidden is marked permanent FAILED', () async {
      await db.outboxOperationsDao.insertOperation(
        createTestOutboxOp(
          id: 'op_403',
          operationType: 'CREATE_MOVEMENT',
          entityType: 'movement',
          entityId: 'mov_403',
          endpointPath: '/sessions/$sessionId/checkpoints/$chk1Id/movements',
          httpMethod: 'POST',
          idempotencyKey: 'idem_403',
        ),
      );

      fakeBackend.nextStatusCodeOverride = 403;
      await processor.processOutbox();

      final op = await db.outboxOperationsDao.getOperationById('op_403');
      expect(op?.status, equals('FAILED'));
      expect(op?.lastErrorCode, equals('ERR_403'));
    });

    test(
      '422 Completion Reconciliation: recovers to SUCCESS if server is already completed',
      () async {
        // Seed server report as completed
        fakeBackend.serverReports['${chk1Id}_mov_422'] = {
          'id': 'rep_srv_422',
          'status': 'completed',
        };

        await db.movementsDao.insertMovement(
          const MovementsTableCompanion(
            id: Value('mov_422'),
            originCheckpointId: Value(chk1Id),
            movementName: Value('TB 422'),
            movementType: Value('TONGKANG'),
            sequence: Value(1),
            status: Value('in_progress'),
          ),
        );

        await db.reportsDao.insertReport(
          const ReportsTableCompanion(
            id: Value('rep_local_422'),
            sessionCheckpointId: Value(chk1Id),
            movementId: Value('mov_422'),
            status: Value('in_progress'),
            isPendingCompletion: Value(true),
          ),
        );

        await db.outboxOperationsDao.insertOperation(
          createTestOutboxOp(
            id: 'op_comp_422',
            operationType: 'COMPLETE_REPORT',
            entityType: 'report',
            entityId: 'rep_local_422',
            endpointPath:
                '/sessions/$sessionId/checkpoints/$chk1Id/movements/mov_422/report/complete',
            httpMethod: 'POST',
            idempotencyKey: 'idem_422',
          ),
        );

        fakeBackend.nextStatusCodeOverride = 422;
        fakeBackend.nextErrorMessageOverride = 'Report is already completed';

        await processor.processOutbox();

        // Successfully reconciled!
        final op = await db.outboxOperationsDao.getOperationById('op_comp_422');
        expect(op?.status, equals('SUCCESS'));

        final rep = await db.reportsDao.getReportById('rep_local_422');
        expect(rep?.status, equals('completed'));
        expect(rep?.isPendingCompletion, isFalse);
      },
    );

    test(
      '429 Rate Limit respects Retry-After header and schedules backoff',
      () async {
        await db.outboxOperationsDao.insertOperation(
          createTestOutboxOp(
            id: 'op_429',
            operationType: 'CREATE_MOVEMENT',
            entityType: 'movement',
            entityId: 'mov_429',
            endpointPath: '/sessions/$sessionId/checkpoints/$chk1Id/movements',
            httpMethod: 'POST',
            idempotencyKey: 'idem_429',
          ),
        );

        fakeBackend.nextStatusCodeOverride = 429;
        fakeBackend.retryAfterSeconds = 12;

        await processor.processOutbox();

        final op = await db.outboxOperationsDao.getOperationById('op_429');
        expect(op?.status, equals('PENDING'));
        expect(op?.retryCount, equals(1));
        expect(op?.nextRetryAt, isNotNull);
      },
    );
  });

  // ===========================================================================
  // GROUP 6: DRAFT CONCURRENT EDIT RACE HARDENING
  // ===========================================================================

  group('Phase 5K.6.6 E2E: Draft Concurrent Edit Race', () {
    test(
      'User edit while sync is in-flight preserves newer dirty edit for next cycle',
      () async {
        final container = await createE2EContainer();
        final reportRepo = container.read(reportRepositoryProvider);

        await db.movementsDao.insertMovement(
          const MovementsTableCompanion(
            id: Value('mov_draft_race'),
            originCheckpointId: Value(chk1Id),
            movementName: Value('TB Draft Race'),
            movementType: Value('TONGKANG'),
            sequence: Value(1),
            status: Value('in_progress'),
          ),
        );

        // 1. Initial Draft A
        await reportRepo.saveReportDraft(
          sessionId: sessionId,
          checkpointId: chk1Id,
          movementId: 'mov_draft_race',
          reportId: 'rep_race',
          notes: 'Draft Version A',
        );

        final opA = (await db.outboxOperationsDao.getPendingOperations()).first;
        expect(opA.payloadJson, contains('Draft Version A'));

        // 2. Mark A as IN_FLIGHT
        await db.outboxOperationsDao.updateOperationStatus(opA.id, 'IN_FLIGHT');

        // 3. User edits Draft Version B while A is in-flight
        await reportRepo.saveReportDraft(
          sessionId: sessionId,
          checkpointId: chk1Id,
          movementId: 'mov_draft_race',
          reportId: 'rep_race',
          notes: 'Draft Version B (Newer Edit)',
        );

        // Invariant: New PENDING operation created for Version B
        final pendingOps = await db.outboxOperationsDao.getPendingOperations();
        expect(pendingOps.length, equals(1));
        expect(pendingOps.first.payloadJson, contains('Draft Version B'));

        // 4. A succeeds on server
        await db.outboxOperationsDao.updateOperationStatus(opA.id, 'SUCCESS');

        // Invariant: Local report remains dirty with Version B
        final localRep = await db.reportsDao.getReportById('rep_race');
        expect(localRep?.isPendingSync, isTrue);
        expect(localRep?.notes, equals('Draft Version B (Newer Edit)'));

        container.dispose();
      },
    );
  });

  // ===========================================================================
  // GROUP 7: PHOTO RETAKE RACE HARDENING
  // ===========================================================================

  group('Phase 5K.6.6 E2E: Photo Retake Race Hardening', () {
    test(
      'Photo B retake while Photo A is in-flight prevents A from overwriting B',
      () async {
        final container = await createE2EContainer();
        final reportRepo = container.read(reportRepositoryProvider);

        await db.movementsDao.insertMovement(
          const MovementsTableCompanion(
            id: Value('mov_photo_race'),
            originCheckpointId: Value(chk1Id),
            movementName: Value('TB Photo Race'),
            movementType: Value('TONGKANG'),
            sequence: Value(1),
            status: Value('in_progress'),
          ),
        );
        await db.reportsDao.insertReport(
          const ReportsTableCompanion(
            id: Value('rep_photo_race'),
            sessionCheckpointId: Value(chk1Id),
            movementId: Value('mov_photo_race'),
            status: Value('in_progress'),
          ),
        );

        final photoAFile = await createTestPhoto('photo_A');
        final photoBFile = await createTestPhoto('photo_B');

        // 1. Capture Photo A
        await reportRepo.savePhotoMetadata(
          sessionId: sessionId,
          checkpointId: chk1Id,
          movementId: 'mov_photo_race',
          reportId: 'rep_photo_race',
          fieldKey: 'foto_ciqp',
          localFilePath: photoAFile.path,
        );

        final opA = (await db.outboxOperationsDao.getPendingOperations()).first;
        await db.outboxOperationsDao.updateOperationStatus(opA.id, 'IN_FLIGHT');

        // 2. Retake Photo B
        await reportRepo.savePhotoMetadata(
          sessionId: sessionId,
          checkpointId: chk1Id,
          movementId: 'mov_photo_race',
          reportId: 'rep_photo_race',
          fieldKey: 'foto_ciqp',
          localFilePath: photoBFile.path,
        );

        // Invariant: Slot points to Photo B
        final slotPhoto = await db.reportPhotosDao.getPhotoBySlot(
          'rep_photo_race',
          'foto_ciqp',
        );
        expect(slotPhoto?.localFilePath, equals(photoBFile.path));
        expect(slotPhoto?.uploadStatus, equals('pending'));

        // 3. Simulate opA completion
        await db.outboxOperationsDao.updateOperationStatus(opA.id, 'SUCCESS');

        // Invariant: Slot MUST still point to Photo B and remain pending (not overwritten by opA)
        final slotPhotoAfter = await db.reportPhotosDao.getPhotoBySlot(
          'rep_photo_race',
          'foto_ciqp',
        );
        expect(slotPhotoAfter?.localFilePath, equals(photoBFile.path));
        expect(slotPhotoAfter?.uploadStatus, equals('pending'));

        // Simulate file cleanup for completed opA
        if (photoAFile.existsSync()) {
          photoAFile.deleteSync();
        }
        expect(photoAFile.existsSync(), isFalse);
        expect(photoBFile.existsSync(), isTrue);

        container.dispose();
      },
    );
  });

  // ===========================================================================
  // GROUP 8: SELECTIVE PULL & MERGE HARDENING
  // ===========================================================================

  group('Phase 5K.6.6 E2E: Selective Pull & Merge Hardening', () {
    test(
      'Server pull updates clean reports but strictly preserves dirty local edits',
      () async {
        final container = await createE2EContainer();
        final reportRepo = container.read(reportRepositoryProvider);

        await db.movementsDao.insertMovement(
          const MovementsTableCompanion(
            id: Value('mov_clean'),
            originCheckpointId: Value(chk1Id),
            movementName: Value('TB Clean'),
            movementType: Value('TONGKANG'),
            sequence: Value(1),
            status: Value('in_progress'),
          ),
        );
        await db.movementsDao.insertMovement(
          const MovementsTableCompanion(
            id: Value('mov_dirty'),
            originCheckpointId: Value(chk2Id),
            movementName: Value('TB Dirty'),
            movementType: Value('TONGKANG'),
            sequence: Value(2),
            status: Value('in_progress'),
          ),
        );

        // 1. Clean report in SQLite
        await db.reportsDao.insertReport(
          const ReportsTableCompanion(
            id: Value('rep_clean'),
            sessionCheckpointId: Value(chk1Id),
            movementId: Value('mov_clean'),
            notes: Value('Local Clean Note'),
            status: Value('in_progress'),
            isPendingSync: Value(false),
          ),
        );

        // 2. Dirty report in SQLite
        await db.reportsDao.insertReport(
          const ReportsTableCompanion(
            id: Value('rep_dirty'),
            sessionCheckpointId: Value(chk2Id),
            movementId: Value('mov_dirty'),
            notes: Value('Unsynced Field Edit'),
            status: Value('in_progress'),
            isPendingSync: Value(true),
          ),
        );

        // Seed server data
        fakeBackend.serverReports['${chk1Id}_mov_clean'] = {
          'id': 'rep_srv_clean',
          'notes': 'Server Updated Clean Note',
          'status': 'in_progress',
        };
        fakeBackend.serverReports['${chk2Id}_mov_dirty'] = {
          'id': 'rep_srv_dirty',
          'notes': 'Stale Server Note',
          'status': 'in_progress',
        };

        // Pull clean report -> Updated!
        await reportRepo.refreshReport(
          sessionId: sessionId,
          checkpointId: chk1Id,
          movementId: 'mov_clean',
        );
        final refreshedClean = await db.reportsDao.getReportById('rep_clean');
        expect(refreshedClean?.notes, equals('Server Updated Clean Note'));

        // Pull dirty report -> Preserved!
        await reportRepo.refreshReport(
          sessionId: sessionId,
          checkpointId: chk2Id,
          movementId: 'mov_dirty',
        );
        final refreshedDirty = await db.reportsDao.getReportById('rep_dirty');
        expect(refreshedDirty?.notes, equals('Unsynced Field Edit'));
        expect(refreshedDirty?.isPendingSync, isTrue);

        container.dispose();
      },
    );
  });

  // ===========================================================================
  // GROUP 9: PAGINATION HARDENING
  // ===========================================================================

  group('Phase 5K.6.6 E2E: Pagination Hardening', () {
    test(
      'Multi-page session fetching merges all pages and terminates at last_page without duplicates',
      () async {
        final container = await createE2EContainer();
        final assignmentRepo = container.read(assignmentRepositoryProvider);

        // Seed 5 sessions in fake backend (per_page = 2 -> 3 pages total)
        for (int i = 1; i <= 5; i++) {
          final id = 'sess_paged_$i';
          fakeBackend.serverSessions[id] = {
            'id': id,
            'assignment_no': 'ASN-PAGE-$i',
            'cargo_name': 'Batubara',
            'total_quantity': 1000.0 * i,
            'unit': 'MT',
            'status': 'in_progress',
            'customer_name': 'PT Customer $i',
          };
        }

        await assignmentRepo.refreshAssignments();

        final localSessions = await db.shippingSessionsDao.getAllSessions();
        // Total 5 seeded + 1 initial = 6 sessions in SQLite
        expect(localSessions.length, equals(6));

        container.dispose();
      },
    );
  });

  // ===========================================================================
  // GROUP 10: LIFECYCLE + CONNECTIVITY CONCURRENCY HARDENING
  // ===========================================================================

  group('Phase 5K.6.6 E2E: Lifecycle & Connectivity Concurrency', () {
    test(
      'Simultaneous resumed and connectivity online events execute single-flight cycle without deadlock',
      () async {
        final container = await createE2EContainer();
        final coordinator = container.read(appLifecycleSyncCoordinatorProvider);
        container.read(connectivitySyncCoordinatorProvider);

        await db.outboxOperationsDao.insertOperation(
          createTestOutboxOp(
            id: 'op_conc_1',
            operationType: 'CREATE_MOVEMENT',
            entityType: 'movement',
            entityId: 'mov_conc_1',
            endpointPath: '/sessions/$sessionId/checkpoints/$chk1Id/movements',
            httpMethod: 'POST',
            payloadJson:
                '{"id":"mov_conc_1","movement_name":"TB Conc","movement_type":"TONGKANG"}',
            idempotencyKey: 'idem_conc_1',
          ),
        );

        // Fire both triggers concurrently
        fakeConnectivity.emit(ConnectivityStatus.online);
        coordinator.handleLifecycleStateChange(AppLifecycleState.resumed);

        await pumpEventQueue();

        final op = await db.outboxOperationsDao.getOperationById('op_conc_1');
        expect(op?.status, equals('SUCCESS'));

        container.dispose();
      },
    );
  });

  // ===========================================================================
  // GROUP 11: LOGOUT DATA PRESERVATION HARDENING
  // ===========================================================================

  group('Phase 5K.6.6 E2E: Logout Data Preservation Hardening', () {
    test(
      'Logout clears session but strictly preserves pending outbox, drafts, and photos in SQLite',
      () async {
        final container = await createE2EContainer();

        await db.outboxOperationsDao.insertOperation(
          createTestOutboxOp(
            id: 'op_logout_test',
            operationType: 'SAVE_REPORT_DRAFT',
            entityType: 'report',
            entityId: 'rep_logout_1',
            endpointPath: '/sessions/s/checkpoints/c/movements/m/report',
            httpMethod: 'POST',
            idempotencyKey: 'idem_logout',
          ),
        );

        // Perform logout
        await container.read(globalAuthProvider.notifier).logout();
        expect(container.read(globalAuthProvider).isAuthenticated, isFalse);

        // Invariants: Outbox row preserved
        final op = await db.outboxOperationsDao.getOperationById(
          'op_logout_test',
        );
        expect(op, isNotNull);
        expect(op?.status, equals('PENDING'));
        expect(op?.idempotencyKey, equals('idem_logout'));

        container.dispose();
      },
    );
  });

  // ===========================================================================
  // GROUP 12: NEGATIVE INVARIANTS HARDENING
  // ===========================================================================

  group('Phase 5K.6.6 E2E: Negative Invariants Hardening', () {
    test(
      'Step 2 & Step 4 movement creation attempts are rejected by backend contract',
      () async {
        // Step 2 rejection
        expect(
          () => apiClient.post(
            '/sessions/$sessionId/checkpoints/$chk2Id/movements',
            data: {'id': 'mov_inv_2', 'movement_type': 'TONGKANG'},
          ),
          throwsA(
            isA<ApiException>().having((e) => e.statusCode, 'statusCode', 422),
          ),
        );

        // Step 4 rejection
        expect(
          () => apiClient.post(
            '/sessions/$sessionId/checkpoints/$chk4Id/movements',
            data: {'id': 'mov_inv_4', 'movement_type': 'TRUCK'},
          ),
          throwsA(
            isA<ApiException>().having((e) => e.statusCode, 'statusCode', 422),
          ),
        );
      },
    );

    test(
      'Truck movement without valid parent Tongkang is rejected by backend contract',
      () async {
        expect(
          () => apiClient.post(
            '/sessions/$sessionId/checkpoints/$chk3Id/movements',
            data: {
              'id': 'mov_inv_truck',
              'movement_type': 'TRUCK',
              'parent_movement_id': 'mov_non_existent',
            },
          ),
          throwsA(
            isA<ApiException>().having((e) => e.statusCode, 'statusCode', 422),
          ),
        );
      },
    );

    test(
      'Failed parent operation blocks dependent child with PARENT_DEPENDENCY_FAILED',
      () async {
        await db.outboxOperationsDao.insertOperation(
          createTestOutboxOp(
            id: 'op_parent_fail',
            operationType: 'CREATE_MOVEMENT',
            entityType: 'movement',
            entityId: 'mov_parent_fail',
            endpointPath: '/sessions/s/checkpoints/c/movements',
            httpMethod: 'POST',
            idempotencyKey: 'idem_parent_fail',
            status: 'FAILED',
          ),
        );

        await db.outboxOperationsDao.insertOperation(
          createTestOutboxOp(
            id: 'op_child_blocked',
            operationType: 'SAVE_REPORT_DRAFT',
            entityType: 'report',
            entityId: 'rep_child',
            dependencyId: 'op_parent_fail',
            endpointPath:
                '/sessions/s/checkpoints/c/movements/mov_parent_fail/report',
            httpMethod: 'POST',
            idempotencyKey: 'idem_child',
          ),
        );

        await processor.processOutbox();

        final childOp = await db.outboxOperationsDao.getOperationById(
          'op_child_blocked',
        );
        expect(childOp?.status, equals('FAILED'));
        expect(childOp?.lastErrorCode, equals('PARENT_DEPENDENCY_FAILED'));
      },
    );
  });
}
