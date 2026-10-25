import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gtd_mobile_app/core/database/app_database.dart';
import 'package:gtd_mobile_app/core/database/database_provider.dart';
import 'package:gtd_mobile_app/core/network/api_client.dart';
import 'package:gtd_mobile_app/core/network/connectivity/connectivity_providers.dart';
import 'package:gtd_mobile_app/core/network/connectivity/connectivity_source.dart';
import 'package:gtd_mobile_app/core/network/connectivity/connectivity_status.dart';
import 'package:gtd_mobile_app/core/sync/app_lifecycle_sync_coordinator.dart';
import 'package:gtd_mobile_app/core/sync/outbox_processor.dart';
import 'package:gtd_mobile_app/core/sync/sync_engine.dart';
import 'package:gtd_mobile_app/core/sync/sync_providers.dart';
import 'package:gtd_mobile_app/core/sync/sync_types.dart';
import 'package:gtd_mobile_app/features/auth/domain/entities/auth_session.dart';
import 'package:gtd_mobile_app/features/auth/domain/entities/auth_user.dart';
import 'package:gtd_mobile_app/features/auth/domain/repositories/auth_repository.dart';
import 'package:gtd_mobile_app/features/auth/presentation/providers/auth_providers.dart';

class ControllableAuthRepo implements AuthRepository {
  AuthSession? storedSession;

  @override
  Future<AuthSession?> restoreSession() async => storedSession;

  @override
  Future<AuthSession> login(
    String email,
    String password, {
    String? deviceName,
  }) async {
    final session = AuthSession(
      token: 'tok_test',
      tokenType: 'Bearer',
      user: AuthUser(
        id: 'u1',
        name: 'Test Worker',
        email: email,
        roles: const ['field-worker'],
        status: 'active',
      ),
    );
    storedSession = session;
    return session;
  }

  @override
  Future<AuthUser> getCurrentUser() async {
    if (storedSession != null) return storedSession!.user;
    throw Exception('Unauthenticated');
  }

  @override
  Future<void> logout() async {
    storedSession = null;
  }
}

class LifecycleCountingSyncEngine extends SyncEngine {
  LifecycleCountingSyncEngine({
    required super.outboxProcessor,
    required super.db,
    required super.apiClient,
  });

  int resumeCallCount = 0;
  int syncNowCallCount = 0;

  @override
  Future<SyncResult> resume() async {
    resumeCallCount++;
    return const SyncResult(success: true);
  }

  @override
  Future<SyncResult> syncNow() async {
    syncNowCallCount++;
    return const SyncResult(success: true);
  }
}

class FakeSuccessfulOutboxProcessor extends OutboxProcessor {
  FakeSuccessfulOutboxProcessor({required super.db, required super.apiClient});

  int processOutboxCallCount = 0;

  @override
  Future<SyncResult> processOutbox() async {
    processOutboxCallCount++;
    return const SyncResult(success: true);
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late AppDatabase db;
  late ApiClient apiClient;
  late FakeSuccessfulOutboxProcessor processor;
  late LifecycleCountingSyncEngine syncEngine;
  late ControllableAuthRepo authRepo;
  late InMemoryConnectivitySource fakeConnectivity;

  setUp(() {
    db = AppDatabase(
      NativeDatabase.memory(
        setup: (raw) => raw.execute('PRAGMA foreign_keys = ON;'),
      ),
    );
    apiClient = ApiClient(initialToken: 'test_token');
    processor = FakeSuccessfulOutboxProcessor(db: db, apiClient: apiClient);
    syncEngine = LifecycleCountingSyncEngine(
      outboxProcessor: processor,
      db: db,
      apiClient: apiClient,
    );
    authRepo = ControllableAuthRepo();
    fakeConnectivity = InMemoryConnectivitySource(
      initialStatus: ConnectivityStatus.online,
    );
  });

  tearDown(() async {
    syncEngine.dispose();
    fakeConnectivity.dispose();
    await db.close();
  });

  Future<ProviderContainer> createContainer({
    ConnectivityStatus connectivity = ConnectivityStatus.online,
    AuthSession? session,
  }) async {
    authRepo.storedSession = session;
    fakeConnectivity.emit(connectivity);

    final container = ProviderContainer(
      overrides: [
        appDatabaseProvider.overrideWithValue(db),
        apiClientProvider.overrideWithValue(apiClient),
        syncEngineProvider.overrideWithValue(syncEngine),
        connectivitySourceProvider.overrideWithValue(fakeConnectivity),
        authRepositoryProvider.overrideWithValue(authRepo),
      ],
    );

    // Eagerly mount core providers so startup restoration completes
    container.read(connectivityStatusProvider);
    container.read(globalAuthProvider);

    await pumpEventQueue();

    return container;
  }

  group('Phase 5K.6.5 AppLifecycleSyncCoordinator Tests', () {
    test(
      '1. resumed + authenticated + online → exactly one resume() call',
      () async {
        final container = await createContainer(
          connectivity: ConnectivityStatus.online,
          session: const AuthSession(
            token: 'valid_tok',
            tokenType: 'Bearer',
            user: AuthUser(
              id: '1',
              name: 'Worker',
              email: 'w@gtd.com',
              roles: [],
              status: 'active',
            ),
          ),
        );

        final coordinator = container.read(appLifecycleSyncCoordinatorProvider);
        final initialResumeCount = syncEngine.resumeCallCount;

        // Simulate app foreground resume
        coordinator.handleLifecycleStateChange(AppLifecycleState.resumed);

        expect(syncEngine.resumeCallCount, initialResumeCount + 1);

        container.dispose();
      },
    );

    test('2. resumed + unauthenticated → no sync', () async {
      final container = await createContainer(
        connectivity: ConnectivityStatus.online,
        session: null, // Unauthenticated
      );

      final coordinator = container.read(appLifecycleSyncCoordinatorProvider);
      final initialResumeCount = syncEngine.resumeCallCount;

      coordinator.handleLifecycleStateChange(AppLifecycleState.resumed);

      expect(syncEngine.resumeCallCount, initialResumeCount);

      container.dispose();
    });

    test('3. resumed + authRequired → no sync', () async {
      final container = await createContainer(
        connectivity: ConnectivityStatus.online,
        session: null,
      );

      container
          .read(globalAuthProvider.notifier)
          .markAuthRequired(message: 'HTTP 401 Session Expired');
      await pumpEventQueue();

      final coordinator = container.read(appLifecycleSyncCoordinatorProvider);
      final initialResumeCount = syncEngine.resumeCallCount;

      coordinator.handleLifecycleStateChange(AppLifecycleState.resumed);

      expect(syncEngine.resumeCallCount, initialResumeCount);

      container.dispose();
    });

    test('4. resumed + offline → no sync', () async {
      final container = await createContainer(
        connectivity: ConnectivityStatus.offline,
        session: const AuthSession(
          token: 'valid_tok',
          tokenType: 'Bearer',
          user: AuthUser(
            id: '1',
            name: 'Worker',
            email: 'w@gtd.com',
            roles: [],
            status: 'active',
          ),
        ),
      );

      final coordinator = container.read(appLifecycleSyncCoordinatorProvider);
      final initialResumeCount = syncEngine.resumeCallCount;

      coordinator.handleLifecycleStateChange(AppLifecycleState.resumed);

      expect(syncEngine.resumeCallCount, initialResumeCount);

      container.dispose();
    });

    test(
      '5. paused → strictly NO sync, NO outbox mutation, NO auth modification',
      () async {
        await db.outboxOperationsDao.insertOperation(
          OutboxOperationsTableCompanion(
            id: const Value('op_paused_test'),
            operationType: const Value('CREATE_MOVEMENT'),
            entityType: const Value('movement'),
            entityId: const Value('mov_p_1'),
            endpointPath: const Value('/api/v1/movements'),
            httpMethod: const Value('POST'),
            payloadJson: const Value('{}'),
            idempotencyKey: const Value('idem_paused_1'),
            status: const Value('PENDING'),
            retryCount: const Value(2),
            createdAt: Value(DateTime.now().toUtc().toIso8601String()),
            updatedAt: Value(DateTime.now().toUtc().toIso8601String()),
          ),
        );

        final container = await createContainer(
          connectivity: ConnectivityStatus.online,
          session: const AuthSession(
            token: 'valid_tok',
            tokenType: 'Bearer',
            user: AuthUser(
              id: '1',
              name: 'Worker',
              email: 'w@gtd.com',
              roles: [],
              status: 'active',
            ),
          ),
        );

        final coordinator = container.read(appLifecycleSyncCoordinatorProvider);
        final initialResumeCount = syncEngine.resumeCallCount;

        // Simulate app paused
        coordinator.handleLifecycleStateChange(AppLifecycleState.paused);

        // Verify no sync
        expect(syncEngine.resumeCallCount, initialResumeCount);

        // Invariants: Outbox operation records, retry counts, idempotency keys completely untouched
        final op = await db.outboxOperationsDao.getOperationById(
          'op_paused_test',
        );
        expect(op, isNotNull);
        expect(op?.status, 'PENDING');
        expect(op?.retryCount, 2);
        expect(op?.idempotencyKey, 'idem_paused_1');

        // Invariant: Auth state preserved
        expect(container.read(globalAuthProvider).isAuthenticated, isTrue);

        container.dispose();
      },
    );

    test('6. inactive → strictly NO sync', () async {
      final container = await createContainer(
        connectivity: ConnectivityStatus.online,
        session: const AuthSession(
          token: 'valid_tok',
          tokenType: 'Bearer',
          user: AuthUser(
            id: '1',
            name: 'Worker',
            email: 'w@gtd.com',
            roles: [],
            status: 'active',
          ),
        ),
      );

      final coordinator = container.read(appLifecycleSyncCoordinatorProvider);
      final initialResumeCount = syncEngine.resumeCallCount;

      coordinator.handleLifecycleStateChange(AppLifecycleState.inactive);

      expect(syncEngine.resumeCallCount, initialResumeCount);

      container.dispose();
    });

    test('7. hidden → strictly NO sync', () async {
      final container = await createContainer(
        connectivity: ConnectivityStatus.online,
        session: const AuthSession(
          token: 'valid_tok',
          tokenType: 'Bearer',
          user: AuthUser(
            id: '1',
            name: 'Worker',
            email: 'w@gtd.com',
            roles: [],
            status: 'active',
          ),
        ),
      );

      final coordinator = container.read(appLifecycleSyncCoordinatorProvider);
      final initialResumeCount = syncEngine.resumeCallCount;

      coordinator.handleLifecycleStateChange(AppLifecycleState.hidden);

      expect(syncEngine.resumeCallCount, initialResumeCount);

      container.dispose();
    });

    test('8. repeated resumed events → deterministic behavior', () async {
      final container = await createContainer(
        connectivity: ConnectivityStatus.online,
        session: const AuthSession(
          token: 'valid_tok',
          tokenType: 'Bearer',
          user: AuthUser(
            id: '1',
            name: 'Worker',
            email: 'w@gtd.com',
            roles: [],
            status: 'active',
          ),
        ),
      );

      final coordinator = container.read(appLifecycleSyncCoordinatorProvider);
      final initialResumeCount = syncEngine.resumeCallCount;

      coordinator.handleLifecycleStateChange(AppLifecycleState.resumed);
      coordinator.handleLifecycleStateChange(AppLifecycleState.resumed);
      coordinator.handleLifecycleStateChange(AppLifecycleState.resumed);

      expect(syncEngine.resumeCallCount, initialResumeCount + 3);

      container.dispose();
    });

    test(
      '9. lifecycle + connectivity transition → both delegate cleanly to SyncEngine.resume()',
      () async {
        // Start offline
        final container = await createContainer(
          connectivity: ConnectivityStatus.offline,
          session: const AuthSession(
            token: 'valid_tok',
            tokenType: 'Bearer',
            user: AuthUser(
              id: '1',
              name: 'Worker',
              email: 'w@gtd.com',
              roles: [],
              status: 'active',
            ),
          ),
        );

        final coordinator = container.read(appLifecycleSyncCoordinatorProvider);
        container.read(
          connectivitySyncCoordinatorProvider,
        ); // mounts connectivity coordinator

        final initialResumeCount = syncEngine.resumeCallCount;

        // 1. Connectivity flips to online
        fakeConnectivity.emit(ConnectivityStatus.online);
        await pumpEventQueue();

        // 2. App returns to foreground
        coordinator.handleLifecycleStateChange(AppLifecycleState.resumed);
        await pumpEventQueue();

        // Both triggers delegate to SyncEngine.resume(), OutboxProcessor protects via single-flight
        expect(syncEngine.resumeCallCount, initialResumeCount + 2);

        container.dispose();
      },
    );

    test(
      '10. coordinator disposal → lifecycle listener removed and further events ignored',
      () async {
        final container = await createContainer(
          connectivity: ConnectivityStatus.online,
          session: const AuthSession(
            token: 'valid_tok',
            tokenType: 'Bearer',
            user: AuthUser(
              id: '1',
              name: 'Worker',
              email: 'w@gtd.com',
              roles: [],
              status: 'active',
            ),
          ),
        );

        final coordinator = container.read(appLifecycleSyncCoordinatorProvider);
        final initialResumeCount = syncEngine.resumeCallCount;

        // Dispose coordinator
        coordinator.dispose();
        expect(coordinator.isDisposed, isTrue);

        // Event after disposal is strictly ignored
        coordinator.handleLifecycleStateChange(AppLifecycleState.resumed);
        expect(syncEngine.resumeCallCount, initialResumeCount);

        container.dispose();
      },
    );
  });

  group('Phase 5K.6.5 Flutter Engine AppLifecycle Integration Widget Test', () {
    testWidgets(
      'Flutter engine AppLifecycleState.resumed triggers coordinator via binding',
      (tester) async {
        authRepo.storedSession = const AuthSession(
          token: 'valid_tok',
          tokenType: 'Bearer',
          user: AuthUser(
            id: '1',
            name: 'Worker',
            email: 'w@gtd.com',
            roles: [],
            status: 'active',
          ),
        );
        fakeConnectivity.emit(ConnectivityStatus.online);

        final container = ProviderContainer(
          overrides: [
            appDatabaseProvider.overrideWithValue(db),
            apiClientProvider.overrideWithValue(apiClient),
            syncEngineProvider.overrideWithValue(syncEngine),
            connectivitySourceProvider.overrideWithValue(fakeConnectivity),
            authRepositoryProvider.overrideWithValue(authRepo),
          ],
        );

        container.read(connectivityStatusProvider);
        container.read(globalAuthProvider);

        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: Builder(
              builder: (context) {
                // Mount lifecycle coordinator
                ProviderScope.containerOf(
                  context,
                ).read(appLifecycleSyncCoordinatorProvider);
                return const SizedBox();
              },
            ),
          ),
        );

        await tester.pump();
        await tester.pump(const Duration(milliseconds: 50));

        final initialResumeCount = syncEngine.resumeCallCount;

        // Simulate system platform lifecycle transition to resumed via Flutter binding
        tester.binding.handleAppLifecycleStateChanged(
          AppLifecycleState.resumed,
        );
        await tester.pump();

        expect(syncEngine.resumeCallCount, initialResumeCount + 1);

        container.dispose();
      },
    );
  });
}
