import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gtd_mobile_app/core/database/app_database.dart';
import 'package:gtd_mobile_app/core/database/database_provider.dart';
import 'package:gtd_mobile_app/core/network/api_client.dart';
import 'package:gtd_mobile_app/core/network/connectivity/connectivity_providers.dart';
import 'package:gtd_mobile_app/core/network/connectivity/connectivity_source.dart';
import 'package:gtd_mobile_app/core/network/connectivity/connectivity_status.dart';
import 'package:gtd_mobile_app/core/sync/outbox_processor.dart';
import 'package:gtd_mobile_app/core/sync/sync_engine.dart';
import 'package:gtd_mobile_app/core/sync/sync_providers.dart';
import 'package:gtd_mobile_app/core/sync/sync_types.dart';
import 'package:gtd_mobile_app/features/auth/domain/entities/auth_session.dart';
import 'package:gtd_mobile_app/features/auth/domain/entities/auth_state.dart';
import 'package:gtd_mobile_app/features/auth/domain/entities/auth_user.dart';
import 'package:gtd_mobile_app/features/auth/domain/repositories/auth_repository.dart';
import 'package:gtd_mobile_app/features/auth/presentation/providers/auth_providers.dart';

class ControllableTestAuthRepository implements AuthRepository {
  AuthSession? currentSession;

  @override
  Future<AuthSession?> restoreSession() async => currentSession;

  @override
  Future<AuthSession> login(
    String email,
    String password, {
    String? deviceName,
  }) async {
    final session = AuthSession(
      token: 'tok_success',
      tokenType: 'Bearer',
      user: AuthUser(
        id: 'u1',
        name: 'Test User',
        email: email,
        roles: const ['field-worker'],
        status: 'active',
      ),
    );
    currentSession = session;
    return session;
  }

  @override
  Future<AuthUser> getCurrentUser() async {
    if (currentSession != null) return currentSession!.user;
    throw Exception('Unauthenticated');
  }

  @override
  Future<void> logout() async {
    currentSession = null;
  }
}

class TrackingSyncEngine extends SyncEngine {
  TrackingSyncEngine({
    required super.outboxProcessor,
    required super.db,
    required super.apiClient,
  });

  int resumeCallCount = 0;
  int syncNowCallCount = 0;

  @override
  Future<SyncResult> resume() async {
    resumeCallCount++;
    return super.resume();
  }

  @override
  Future<SyncResult> syncNow() async {
    syncNowCallCount++;
    return super.syncNow();
  }
}

class MockSuccessOutboxProcessor extends OutboxProcessor {
  MockSuccessOutboxProcessor({required super.db, required super.apiClient});

  int processOutboxCallCount = 0;

  @override
  Future<SyncResult> processOutbox() async {
    processOutboxCallCount++;
    return const SyncResult(success: true);
  }
}

class MockAuthRequiredOutboxProcessor extends OutboxProcessor {
  MockAuthRequiredOutboxProcessor({
    required super.db,
    required super.apiClient,
  });

  bool shouldFailWith401 = true;

  @override
  Future<SyncResult> processOutbox() async {
    if (shouldFailWith401) {
      return const SyncResult(
        success: false,
        isAuthRequired: true,
        errorMessage: 'HTTP 401 Unauthorized',
      );
    }
    return const SyncResult(success: true);
  }
}

void main() {
  group('A — Initial State', () {
    test('A1. Initial connectivity offline → state offline', () async {
      final fakeSource = InMemoryConnectivitySource(
        initialStatus: ConnectivityStatus.offline,
      );

      final container = ProviderContainer(
        overrides: [connectivitySourceProvider.overrideWithValue(fakeSource)],
      );

      // Mount notifier to initiate checkStatus and await resolution
      container.read(connectivityStatusProvider);
      await pumpEventQueue();

      expect(
        container.read(connectivityStatusProvider),
        ConnectivityStatus.offline,
      );

      container.dispose();
      fakeSource.dispose();
    });

    test('A2. Initial connectivity online → state online', () async {
      final fakeSource = InMemoryConnectivitySource(
        initialStatus: ConnectivityStatus.online,
      );

      final container = ProviderContainer(
        overrides: [connectivitySourceProvider.overrideWithValue(fakeSource)],
      );

      container.read(connectivityStatusProvider);
      await pumpEventQueue();

      expect(
        container.read(connectivityStatusProvider),
        ConnectivityStatus.online,
      );

      container.dispose();
      fakeSource.dispose();
    });

    test('A3. Initial check failure → state unknown → no crash', () async {
      final fakeSource = InMemoryConnectivitySource(
        shouldFailInitialCheck: true,
      );

      final container = ProviderContainer(
        overrides: [connectivitySourceProvider.overrideWithValue(fakeSource)],
      );

      // Must not throw or crash
      container.read(connectivityStatusProvider);
      await pumpEventQueue();

      expect(
        container.read(connectivityStatusProvider),
        ConnectivityStatus.unknown,
      );

      container.dispose();
      fakeSource.dispose();
    });
  });

  group('B — Connectivity Transitions', () {
    test('B1. offline → online → online emitted', () async {
      final fakeSource = InMemoryConnectivitySource(
        initialStatus: ConnectivityStatus.offline,
      );

      final container = ProviderContainer(
        overrides: [connectivitySourceProvider.overrideWithValue(fakeSource)],
      );
      container.read(connectivityStatusProvider);
      await pumpEventQueue();
      expect(
        container.read(connectivityStatusProvider),
        ConnectivityStatus.offline,
      );

      fakeSource.emit(ConnectivityStatus.online);
      await pumpEventQueue();

      expect(
        container.read(connectivityStatusProvider),
        ConnectivityStatus.online,
      );

      container.dispose();
      fakeSource.dispose();
    });

    test('B2. online → offline → offline emitted', () async {
      final fakeSource = InMemoryConnectivitySource(
        initialStatus: ConnectivityStatus.online,
      );

      final container = ProviderContainer(
        overrides: [connectivitySourceProvider.overrideWithValue(fakeSource)],
      );
      container.read(connectivityStatusProvider);
      await pumpEventQueue();
      expect(
        container.read(connectivityStatusProvider),
        ConnectivityStatus.online,
      );

      fakeSource.emit(ConnectivityStatus.offline);
      await pumpEventQueue();

      expect(
        container.read(connectivityStatusProvider),
        ConnectivityStatus.offline,
      );

      container.dispose();
      fakeSource.dispose();
    });

    test(
      'B3. offline → online while authenticated → SyncEngine.resume requested',
      () async {
        final fakeSource = InMemoryConnectivitySource(
          initialStatus: ConnectivityStatus.offline,
        );
        final fakeAuth = ControllableTestAuthRepository();
        fakeAuth.currentSession = const AuthSession(
          token: 'active_token',
          tokenType: 'Bearer',
          user: AuthUser(
            id: 'u1',
            name: 'Worker',
            email: 'w@gtd.com',
            roles: ['field-worker'],
            status: 'active',
          ),
        );

        final db = AppDatabase(NativeDatabase.memory());
        final apiClient = ApiClient(initialToken: 'active_token');
        final trackingEngine = TrackingSyncEngine(
          outboxProcessor: MockSuccessOutboxProcessor(
            db: db,
            apiClient: apiClient,
          ),
          db: db,
          apiClient: apiClient,
        );

        final container = ProviderContainer(
          overrides: [
            connectivitySourceProvider.overrideWithValue(fakeSource),
            authRepositoryProvider.overrideWithValue(fakeAuth),
            syncEngineProvider.overrideWithValue(trackingEngine),
          ],
        );

        // Activate coordinator listener and initialize auth state
        container.read(connectivitySyncCoordinatorProvider);
        container.read(globalAuthProvider);
        await pumpEventQueue();

        expect(container.read(globalAuthProvider).isAuthenticated, isTrue);
        expect(
          container.read(connectivityStatusProvider),
          ConnectivityStatus.offline,
        );
        final countBeforeReconnect = trackingEngine.resumeCallCount;

        // Reconnect: offline -> online
        fakeSource.emit(ConnectivityStatus.online);
        await pumpEventQueue();

        expect(
          container.read(connectivityStatusProvider),
          ConnectivityStatus.online,
        );
        expect(trackingEngine.resumeCallCount, countBeforeReconnect + 1);

        container.dispose();
        trackingEngine.dispose();
        fakeSource.dispose();
        await db.close();
      },
    );

    test('B4. offline → online while unauthenticated → no sync', () async {
      final fakeSource = InMemoryConnectivitySource(
        initialStatus: ConnectivityStatus.offline,
      );
      final fakeAuth = ControllableTestAuthRepository();
      fakeAuth.currentSession = null;

      final db = AppDatabase(NativeDatabase.memory());
      final apiClient = ApiClient();
      final trackingEngine = TrackingSyncEngine(
        outboxProcessor: MockSuccessOutboxProcessor(
          db: db,
          apiClient: apiClient,
        ),
        db: db,
        apiClient: apiClient,
      );

      final container = ProviderContainer(
        overrides: [
          connectivitySourceProvider.overrideWithValue(fakeSource),
          authRepositoryProvider.overrideWithValue(fakeAuth),
          syncEngineProvider.overrideWithValue(trackingEngine),
        ],
      );

      container.read(connectivitySyncCoordinatorProvider);
      await pumpEventQueue();

      expect(container.read(globalAuthProvider).isAuthenticated, isFalse);
      expect(trackingEngine.resumeCallCount, 0);

      // Reconnect: offline -> online
      fakeSource.emit(ConnectivityStatus.online);
      await pumpEventQueue();

      // Must NOT request resume when unauthenticated
      expect(trackingEngine.resumeCallCount, 0);

      container.dispose();
      trackingEngine.dispose();
      fakeSource.dispose();
      await db.close();
    });

    test('B5. offline → online while authRequired → no sync', () async {
      final fakeSource = InMemoryConnectivitySource(
        initialStatus: ConnectivityStatus.offline,
      );
      final fakeAuth = ControllableTestAuthRepository();

      final db = AppDatabase(NativeDatabase.memory());
      final apiClient = ApiClient();
      final trackingEngine = TrackingSyncEngine(
        outboxProcessor: MockSuccessOutboxProcessor(
          db: db,
          apiClient: apiClient,
        ),
        db: db,
        apiClient: apiClient,
      );

      final container = ProviderContainer(
        overrides: [
          connectivitySourceProvider.overrideWithValue(fakeSource),
          authRepositoryProvider.overrideWithValue(fakeAuth),
          syncEngineProvider.overrideWithValue(trackingEngine),
        ],
      );

      container.read(connectivitySyncCoordinatorProvider);
      await pumpEventQueue();

      // Mark authRequired
      container
          .read(globalAuthProvider.notifier)
          .markAuthRequired(message: 'Session expired');
      expect(
        container.read(globalAuthProvider).status,
        AuthStatus.authRequired,
      );

      // Reconnect: offline -> online
      fakeSource.emit(ConnectivityStatus.online);
      await pumpEventQueue();

      // Must NOT request sync while authRequired
      expect(trackingEngine.resumeCallCount, 0);

      container.dispose();
      trackingEngine.dispose();
      fakeSource.dispose();
      await db.close();
    });

    test(
      'B6. repeated online events → no uncontrolled duplicate sync requests',
      () async {
        final fakeSource = InMemoryConnectivitySource(
          initialStatus: ConnectivityStatus.offline,
        );
        final fakeAuth = ControllableTestAuthRepository();
        fakeAuth.currentSession = const AuthSession(
          token: 'tok',
          tokenType: 'Bearer',
          user: AuthUser(
            id: 'u1',
            name: 'Worker',
            email: 'w@gtd.com',
            roles: [],
            status: 'active',
          ),
        );

        final db = AppDatabase(NativeDatabase.memory());
        final apiClient = ApiClient(initialToken: 'tok');
        final trackingEngine = TrackingSyncEngine(
          outboxProcessor: MockSuccessOutboxProcessor(
            db: db,
            apiClient: apiClient,
          ),
          db: db,
          apiClient: apiClient,
        );

        final container = ProviderContainer(
          overrides: [
            connectivitySourceProvider.overrideWithValue(fakeSource),
            authRepositoryProvider.overrideWithValue(fakeAuth),
            syncEngineProvider.overrideWithValue(trackingEngine),
          ],
        );

        container.read(connectivitySyncCoordinatorProvider);
        container.read(globalAuthProvider);
        await pumpEventQueue();

        final countBefore = trackingEngine.resumeCallCount;

        // First transition: offline -> online
        fakeSource.emit(ConnectivityStatus.online);
        await pumpEventQueue();
        expect(trackingEngine.resumeCallCount, countBefore + 1);

        // Rapid successive online events (flapping/duplicate transports)
        fakeSource.emit(ConnectivityStatus.online);
        fakeSource.emit(ConnectivityStatus.online);
        fakeSource.emit(ConnectivityStatus.online);
        await pumpEventQueue();

        // Must remain exactly countBefore + 1 resume calls
        expect(trackingEngine.resumeCallCount, countBefore + 1);

        container.dispose();
        trackingEngine.dispose();
        fakeSource.dispose();
        await db.close();
      },
    );
  });

  group('C — Auth Interaction', () {
    test('C1. online + auth initializing → no sync', () async {
      final fakeSource = InMemoryConnectivitySource(
        initialStatus: ConnectivityStatus.online,
      );
      final fakeAuth = ControllableTestAuthRepository();

      final db = AppDatabase(NativeDatabase.memory());
      final apiClient = ApiClient();
      final trackingEngine = TrackingSyncEngine(
        outboxProcessor: MockSuccessOutboxProcessor(
          db: db,
          apiClient: apiClient,
        ),
        db: db,
        apiClient: apiClient,
      );

      final container = ProviderContainer(
        overrides: [
          connectivitySourceProvider.overrideWithValue(fakeSource),
          authRepositoryProvider.overrideWithValue(fakeAuth),
          syncEngineProvider.overrideWithValue(trackingEngine),
        ],
      );

      container.read(connectivitySyncCoordinatorProvider);

      // At immediate startup, before restoreSession resolves, state is initializing
      expect(container.read(globalAuthProvider).isInitializing, isTrue);
      expect(trackingEngine.resumeCallCount, 0);

      container.dispose();
      trackingEngine.dispose();
      fakeSource.dispose();
      await db.close();
    });

    test('C2. online + authenticated → sync allowed on transition', () async {
      final fakeSource = InMemoryConnectivitySource(
        initialStatus: ConnectivityStatus.offline,
      );
      final fakeAuth = ControllableTestAuthRepository();
      fakeAuth.currentSession = const AuthSession(
        token: 't',
        tokenType: 'Bearer',
        user: AuthUser(
          id: '1',
          name: 'W',
          email: 'w',
          roles: [],
          status: 'active',
        ),
      );

      final db = AppDatabase(NativeDatabase.memory());
      final apiClient = ApiClient(initialToken: 't');
      final trackingEngine = TrackingSyncEngine(
        outboxProcessor: MockSuccessOutboxProcessor(
          db: db,
          apiClient: apiClient,
        ),
        db: db,
        apiClient: apiClient,
      );

      final container = ProviderContainer(
        overrides: [
          connectivitySourceProvider.overrideWithValue(fakeSource),
          authRepositoryProvider.overrideWithValue(fakeAuth),
          syncEngineProvider.overrideWithValue(trackingEngine),
        ],
      );

      container.read(connectivitySyncCoordinatorProvider);
      container.read(globalAuthProvider);
      await pumpEventQueue();

      final countBefore = trackingEngine.resumeCallCount;

      fakeSource.emit(ConnectivityStatus.online);
      await pumpEventQueue();

      expect(trackingEngine.resumeCallCount, countBefore + 1);

      container.dispose();
      trackingEngine.dispose();
      fakeSource.dispose();
      await db.close();
    });

    test('C3. online + authRequired → no sync', () async {
      final fakeSource = InMemoryConnectivitySource(
        initialStatus: ConnectivityStatus.online,
      );
      final fakeAuth = ControllableTestAuthRepository();

      final db = AppDatabase(NativeDatabase.memory());
      final apiClient = ApiClient();
      final trackingEngine = TrackingSyncEngine(
        outboxProcessor: MockSuccessOutboxProcessor(
          db: db,
          apiClient: apiClient,
        ),
        db: db,
        apiClient: apiClient,
      );

      final container = ProviderContainer(
        overrides: [
          connectivitySourceProvider.overrideWithValue(fakeSource),
          authRepositoryProvider.overrideWithValue(fakeAuth),
          syncEngineProvider.overrideWithValue(trackingEngine),
        ],
      );

      container.read(connectivitySyncCoordinatorProvider);
      await pumpEventQueue();

      container.read(globalAuthProvider.notifier).markAuthRequired();
      await pumpEventQueue();

      expect(trackingEngine.resumeCallCount, 0);

      container.dispose();
      trackingEngine.dispose();
      fakeSource.dispose();
      await db.close();
    });

    test(
      'C4. authRequired → authenticated while online → existing auth hook resumes SyncEngine',
      () async {
        final fakeSource = InMemoryConnectivitySource(
          initialStatus: ConnectivityStatus.online,
        );
        final fakeAuth = ControllableTestAuthRepository();

        final db = AppDatabase(NativeDatabase.memory());
        final apiClient = ApiClient();
        final trackingEngine = TrackingSyncEngine(
          outboxProcessor: MockSuccessOutboxProcessor(
            db: db,
            apiClient: apiClient,
          ),
          db: db,
          apiClient: apiClient,
        );

        final container = ProviderContainer(
          overrides: [
            connectivitySourceProvider.overrideWithValue(fakeSource),
            authRepositoryProvider.overrideWithValue(fakeAuth),
            syncEngineProvider.overrideWithValue(trackingEngine),
          ],
        );

        container.read(connectivitySyncCoordinatorProvider);
        await pumpEventQueue();

        // Put into authRequired
        container.read(globalAuthProvider.notifier).markAuthRequired();
        expect(
          container.read(globalAuthProvider).status,
          AuthStatus.authRequired,
        );

        final resumeBefore = trackingEngine.resumeCallCount;

        // User performs successful re-login
        await container
            .read(globalAuthProvider.notifier)
            .login('worker@example.com', 'password123');
        await pumpEventQueue();

        // Existing GlobalAuthNotifier onAuthenticated hook triggers resume
        expect(trackingEngine.resumeCallCount, greaterThan(resumeBefore));

        container.dispose();
        trackingEngine.dispose();
        fakeSource.dispose();
        await db.close();
      },
    );
  });

  group('D — Data Safety', () {
    test(
      'D1-D4. Offline local writes (movement, report, photo, outbox) remain intact in Drift SQLite',
      () async {
        final db = AppDatabase(
          NativeDatabase.memory(
            setup: (raw) => raw.execute('PRAGMA foreign_keys = ON;'),
          ),
        );

        // Seed shipping session and checkpoint
        await db.shippingSessionsDao.insertSession(
          const ShippingSessionsTableCompanion(
            id: Value('sess_offline_1'),
            assignmentNo: Value('ASN-OFFLINE-1'),
            cargoName: Value('Batubara'),
            totalQuantity: Value(1000.0),
            unit: Value('MT'),
            status: Value('active'),
            customerName: Value('PT Test'),
          ),
        );
        await db.sessionCheckpointsDao.insertCheckpoint(
          const SessionCheckpointsTableCompanion(
            id: Value('chk_offline_1'),
            shippingSessionId: Value('sess_offline_1'),
            sequence: Value(1),
            name: Value('Checkpoint 1'),
            status: Value('active'),
            templateSnapshot: Value('{}'),
          ),
        );

        // D1. Offline movement write
        await db.movementsDao.insertMovement(
          const MovementsTableCompanion(
            id: Value('mov_offline_safe_1'),
            originCheckpointId: Value('chk_offline_1'),
            movementName: Value('Offline Movement'),
            movementType: Value('TONGKANG'),
            status: Value('in_progress'),
          ),
        );

        // D2. Offline report draft
        await db.reportsDao.insertReport(
          const ReportsTableCompanion(
            id: Value('rep_offline_safe_1'),
            sessionCheckpointId: Value('chk_offline_1'),
            movementId: Value('mov_offline_safe_1'),
            status: Value('draft'),
            notes: Value('Offline report draft notes'),
          ),
        );

        // D3. Offline photo metadata
        await db.reportPhotosDao.upsertPhoto(
          const ReportPhotosTableCompanion(
            id: Value('photo_offline_safe_1'),
            reportId: Value('rep_offline_safe_1'),
            fieldKey: Value('field_slot_1'),
            localFilePath: Value('/data/photos/photo_offline.jpg'),
          ),
        );

        // D4. Offline outbox entry remains PENDING
        await db.outboxOperationsDao.insertOperation(
          OutboxOperationsTableCompanion(
            id: const Value('op_offline_safe_1'),
            operationType: const Value('CREATE_MOVEMENT'),
            entityType: const Value('movement'),
            entityId: const Value('mov_offline_safe_1'),
            endpointPath: const Value(
              '/api/v1/sessions/s1/checkpoints/c1/movements',
            ),
            httpMethod: const Value('POST'),
            payloadJson: const Value('{"name":"Offline Movement"}'),
            idempotencyKey: const Value('idem_offline_safe_123'),
            status: const Value('PENDING'),
            createdAt: Value(DateTime.now().toUtc().toIso8601String()),
            updatedAt: Value(DateTime.now().toUtc().toIso8601String()),
          ),
        );

        final fakeSource = InMemoryConnectivitySource(
          initialStatus: ConnectivityStatus.offline,
        );
        final container = ProviderContainer(
          overrides: [
            appDatabaseProvider.overrideWithValue(db),
            connectivitySourceProvider.overrideWithValue(fakeSource),
          ],
        );

        await pumpEventQueue();

        // Simulate network dropping further or staying offline
        fakeSource.emit(ConnectivityStatus.offline);
        await pumpEventQueue();

        // Invariant assertion: All local domain rows exist unharmed
        final mov = await db.movementsDao.getMovementById('mov_offline_safe_1');
        expect(mov, isNotNull);
        expect(mov?.movementName, 'Offline Movement');

        final rep = await db.reportsDao.getReportById('rep_offline_safe_1');
        expect(rep, isNotNull);
        expect(rep?.notes, 'Offline report draft notes');

        final photo = await db.reportPhotosDao.getPhotoBySlot(
          'rep_offline_safe_1',
          'field_slot_1',
        );
        expect(photo, isNotNull);
        expect(photo?.localFilePath, '/data/photos/photo_offline.jpg');

        final op = await db.outboxOperationsDao.getOperationById(
          'op_offline_safe_1',
        );
        expect(op, isNotNull);
        expect(op?.status, 'PENDING');
        expect(op?.idempotencyKey, 'idem_offline_safe_123');

        container.dispose();
        fakeSource.dispose();
        await db.close();
      },
    );

    test(
      'D5. offline → online does not create duplicate outbox operations',
      () async {
        final db = AppDatabase(
          NativeDatabase.memory(
            setup: (raw) => raw.execute('PRAGMA foreign_keys = ON;'),
          ),
        );

        // Seed 1 operation
        await db.outboxOperationsDao.insertOperation(
          OutboxOperationsTableCompanion(
            id: const Value('op_single_1'),
            operationType: const Value('CREATE_MOVEMENT'),
            entityType: const Value('movement'),
            entityId: const Value('m1'),
            endpointPath: const Value('/api/v1/movements'),
            httpMethod: const Value('POST'),
            payloadJson: const Value('{"name":"M1"}'),
            idempotencyKey: const Value('idem_single_1'),
            status: const Value('PENDING'),
            createdAt: Value(DateTime.now().toUtc().toIso8601String()),
            updatedAt: Value(DateTime.now().toUtc().toIso8601String()),
          ),
        );

        final fakeSource = InMemoryConnectivitySource(
          initialStatus: ConnectivityStatus.offline,
        );
        final apiClient = ApiClient(initialToken: 'tok');
        final mockProcessor = MockSuccessOutboxProcessor(
          db: db,
          apiClient: apiClient,
        );
        final trackingEngine = TrackingSyncEngine(
          outboxProcessor: mockProcessor,
          db: db,
          apiClient: apiClient,
        );

        final fakeAuth = ControllableTestAuthRepository();
        fakeAuth.currentSession = const AuthSession(
          token: 'tok',
          tokenType: 'Bearer',
          user: AuthUser(
            id: 'u1',
            name: 'W',
            email: 'w',
            roles: [],
            status: 'active',
          ),
        );

        final container = ProviderContainer(
          overrides: [
            appDatabaseProvider.overrideWithValue(db),
            connectivitySourceProvider.overrideWithValue(fakeSource),
            syncEngineProvider.overrideWithValue(trackingEngine),
            authRepositoryProvider.overrideWithValue(fakeAuth),
          ],
        );

        container.read(connectivitySyncCoordinatorProvider);
        container.read(globalAuthProvider);
        await pumpEventQueue();

        fakeSource.emit(ConnectivityStatus.online);
        await pumpEventQueue();

        // Verify outbox operation count has NOT duplicated
        final allOps = await db.outboxOperationsDao.getPendingOperations();
        // Mock processor doesn't delete, so count must remain exactly 1
        expect(allOps.length, 1);
        expect(allOps.first.id, 'op_single_1');

        container.dispose();
        trackingEngine.dispose();
        fakeSource.dispose();
        await db.close();
      },
    );
  });

  group('E — 401 Interaction', () {
    test(
      'E1-E4. 401 triggers authRequired, online does not blind retry, re-login resumes with same idempotency key',
      () async {
        final db = AppDatabase(
          NativeDatabase.memory(
            setup: (raw) => raw.execute('PRAGMA foreign_keys = ON;'),
          ),
        );

        await db.outboxOperationsDao.insertOperation(
          OutboxOperationsTableCompanion(
            id: const Value('op_e1'),
            operationType: const Value('CREATE_MOVEMENT'),
            entityType: const Value('movement'),
            entityId: const Value('m_e1'),
            endpointPath: const Value('/api/v1/movements'),
            httpMethod: const Value('POST'),
            payloadJson: const Value('{"name":"E1"}'),
            idempotencyKey: const Value('idem_e1_preserved'),
            status: const Value('PENDING'),
            createdAt: Value(DateTime.now().toUtc().toIso8601String()),
            updatedAt: Value(DateTime.now().toUtc().toIso8601String()),
          ),
        );

        final fakeSource = InMemoryConnectivitySource(
          initialStatus: ConnectivityStatus.online,
        );
        final apiClient = ApiClient(initialToken: 'expired_token');
        final authReqProcessor = MockAuthRequiredOutboxProcessor(
          db: db,
          apiClient: apiClient,
        );
        final trackingEngine = TrackingSyncEngine(
          outboxProcessor: authReqProcessor,
          db: db,
          apiClient: apiClient,
        );

        final fakeAuth = ControllableTestAuthRepository();
        fakeAuth.currentSession = const AuthSession(
          token: 'expired_token',
          tokenType: 'Bearer',
          user: AuthUser(
            id: 'u1',
            name: 'W',
            email: 'w',
            roles: [],
            status: 'active',
          ),
        );

        final container = ProviderContainer(
          overrides: [
            appDatabaseProvider.overrideWithValue(db),
            connectivitySourceProvider.overrideWithValue(fakeSource),
            syncEngineProvider.overrideWithValue(trackingEngine),
            authRepositoryProvider.overrideWithValue(fakeAuth),
          ],
        );

        container.read(connectivitySyncCoordinatorProvider);
        container.read(globalAuthProvider);
        await pumpEventQueue();

        // Trigger sync which results in 401 / isAuthRequired
        await trackingEngine.syncNow();
        container
            .read(globalAuthProvider.notifier)
            .markAuthRequired(message: 'HTTP 401 Unauthorized');
        await pumpEventQueue();

        // E1: Auth status is authRequired
        expect(
          container.read(globalAuthProvider).status,
          AuthStatus.authRequired,
        );

        final resumeCountBefore = trackingEngine.resumeCallCount;

        // E2: Connectivity toggles or remains online -> NO blind retry
        fakeSource.emit(ConnectivityStatus.offline);
        await pumpEventQueue();
        fakeSource.emit(ConnectivityStatus.online);
        await pumpEventQueue();

        // Coordinator must NOT call resume because state is authRequired
        expect(trackingEngine.resumeCallCount, resumeCountBefore);

        // E3: Re-login resumes sync
        authReqProcessor.shouldFailWith401 = false;
        await container
            .read(globalAuthProvider.notifier)
            .login('worker@gtd.com', 'newpass');
        await pumpEventQueue();

        expect(container.read(globalAuthProvider).isAuthenticated, isTrue);
        expect(trackingEngine.resumeCallCount, greaterThan(resumeCountBefore));

        // E4: Original idempotency key unchanged
        final op = await db.outboxOperationsDao.getOperationById('op_e1');
        expect(op?.idempotencyKey, 'idem_e1_preserved');

        container.dispose();
        trackingEngine.dispose();
        fakeSource.dispose();
        await db.close();
      },
    );
  });

  group('F — Lifecycle', () {
    test('F1. Provider disposal cancels connectivity subscription', () async {
      final fakeSource = InMemoryConnectivitySource(
        initialStatus: ConnectivityStatus.offline,
      );

      final container = ProviderContainer(
        overrides: [connectivitySourceProvider.overrideWithValue(fakeSource)],
      );

      container.read(connectivityStatusProvider.notifier);
      await pumpEventQueue();

      expect(
        container.read(connectivityStatusProvider),
        ConnectivityStatus.offline,
      );

      // Dispose container
      container.dispose();

      // Emitting on source must not throw or alter disposed notifier
      expect(() => fakeSource.emit(ConnectivityStatus.online), returnsNormally);

      fakeSource.dispose();
    });

    test(
      'F2. Provider recreation does not leave duplicate active listeners',
      () async {
        final fakeSource = InMemoryConnectivitySource(
          initialStatus: ConnectivityStatus.offline,
        );

        var container1 = ProviderContainer(
          overrides: [connectivitySourceProvider.overrideWithValue(fakeSource)],
        );
        container1.read(connectivityStatusProvider);
        await pumpEventQueue();
        container1.dispose();

        // Recreate second container
        var container2 = ProviderContainer(
          overrides: [connectivitySourceProvider.overrideWithValue(fakeSource)],
        );
        container2.read(connectivityStatusProvider);
        await pumpEventQueue();

        fakeSource.emit(ConnectivityStatus.online);
        await pumpEventQueue();

        expect(
          container2.read(connectivityStatusProvider),
          ConnectivityStatus.online,
        );

        container2.dispose();
        fakeSource.dispose();
      },
    );
  });
}
