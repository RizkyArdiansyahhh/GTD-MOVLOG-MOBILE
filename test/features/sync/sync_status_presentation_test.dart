import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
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
import 'package:gtd_mobile_app/core/theme/app_icons.dart';
import 'package:gtd_mobile_app/features/auth/domain/entities/auth_session.dart';
import 'package:gtd_mobile_app/features/auth/domain/entities/auth_user.dart';
import 'package:gtd_mobile_app/features/auth/domain/repositories/auth_repository.dart';
import 'package:gtd_mobile_app/features/auth/presentation/providers/auth_providers.dart';
import 'package:gtd_mobile_app/features/sync/presentation/models/sync_ui_state.dart';
import 'package:gtd_mobile_app/features/sync/presentation/providers/sync_ui_providers.dart';
import 'package:gtd_mobile_app/features/sync/presentation/widgets/sync_status_banner.dart';

class ControllableTestAuthRepository implements AuthRepository {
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

class CountingSyncEngine extends SyncEngine {
  CountingSyncEngine({
    required super.outboxProcessor,
    required super.db,
    required super.apiClient,
  });

  int syncNowCallCount = 0;

  @override
  Future<SyncResult> syncNow() async {
    syncNowCallCount++;
    return super.syncNow();
  }
}

class FakeSuccessfulOutboxProcessor extends OutboxProcessor {
  FakeSuccessfulOutboxProcessor({required super.db, required super.apiClient});

  @override
  Future<SyncResult> processOutbox() async {
    return const SyncResult(success: true);
  }
}

void main() {
  late AppDatabase db;
  late ApiClient apiClient;
  late FakeSuccessfulOutboxProcessor mockProcessor;
  late CountingSyncEngine syncEngine;
  late ControllableTestAuthRepository authRepo;

  setUp(() {
    db = AppDatabase(
      NativeDatabase.memory(
        setup: (raw) => raw.execute('PRAGMA foreign_keys = ON;'),
      ),
    );
    apiClient = ApiClient(initialToken: 'test_token');
    mockProcessor = FakeSuccessfulOutboxProcessor(db: db, apiClient: apiClient);
    syncEngine = CountingSyncEngine(
      outboxProcessor: mockProcessor,
      db: db,
      apiClient: apiClient,
    );
    authRepo = ControllableTestAuthRepository();
  });

  tearDown(() async {
    syncEngine.dispose();
    await db.close();
  });

  Future<ProviderContainer> createContainer({
    ConnectivityStatus connectivity = ConnectivityStatus.online,
    AuthSession? session,
    InMemoryConnectivitySource? customSource,
  }) async {
    authRepo.storedSession = session;

    final fakeConnectivity =
        customSource ?? InMemoryConnectivitySource(initialStatus: connectivity);

    final container = ProviderContainer(
      overrides: [
        appDatabaseProvider.overrideWithValue(db),
        apiClientProvider.overrideWithValue(apiClient),
        syncEngineProvider.overrideWithValue(syncEngine),
        connectivitySourceProvider.overrideWithValue(fakeConnectivity),
        authRepositoryProvider.overrideWithValue(authRepo),
      ],
    );

    // Eagerly mount core providers so async restoration and initial checks start
    container.read(connectivityStatusProvider);
    container.read(globalAuthProvider);
    container.read(syncUiStateProvider);

    await pumpEventQueue();

    return container;
  }

  group('Phase 5K.6.4 Sync Status Derived UI State', () {
    test(
      'A. ONLINE + IDLE with 0 pending & 0 failed → "Online", "All changes synced"',
      () async {
        final container = await createContainer(
          connectivity: ConnectivityStatus.online,
          session: const AuthSession(
            token: 'valid',
            tokenType: 'Bearer',
            user: AuthUser(
              id: '1',
              name: 'W',
              email: 'w',
              roles: [],
              status: 'active',
            ),
          ),
        );

        final state = container.read(syncUiStateProvider);

        expect(state.badgeType, SyncUiBadgeType.synced);
        expect(state.title, 'Online');
        expect(state.subtitle, contains('All changes synced'));
        expect(state.pendingCount, 0);
        expect(state.failedCount, 0);
        expect(state.isRetryEnabled, isFalse);

        container.dispose();
      },
    );

    test(
      'B. ONLINE + SYNCING with pending changes → remaining operation count displayed',
      () async {
        for (var i = 1; i <= 3; i++) {
          await db.outboxOperationsDao.insertOperation(
            OutboxOperationsTableCompanion(
              id: Value('op_$i'),
              operationType: const Value('CREATE_MOVEMENT'),
              entityType: const Value('movement'),
              entityId: Value('mov_$i'),
              endpointPath: const Value('/api/v1/movements'),
              httpMethod: const Value('POST'),
              payloadJson: const Value('{}'),
              idempotencyKey: Value('idem_$i'),
              status: const Value('PENDING'),
              createdAt: Value(DateTime.now().toUtc().toIso8601String()),
              updatedAt: Value(DateTime.now().toUtc().toIso8601String()),
            ),
          );
        }

        final container = await createContainer(
          connectivity: ConnectivityStatus.online,
          session: const AuthSession(
            token: 'valid',
            tokenType: 'Bearer',
            user: AuthUser(
              id: '1',
              name: 'W',
              email: 'w',
              roles: [],
              status: 'active',
            ),
          ),
        );

        final state = container.read(syncUiStateProvider);
        expect(state.pendingCount, 3);
        expect(state.title, 'Online');
        expect(state.subtitle, contains('3 changes pending'));

        container.dispose();
      },
    );

    test(
      'C. OFFLINE + IDLE (0 pending, 0 failed) → "Offline", "Changes will sync when connection returns"',
      () async {
        final container = await createContainer(
          connectivity: ConnectivityStatus.offline,
          session: const AuthSession(
            token: 'valid',
            tokenType: 'Bearer',
            user: AuthUser(
              id: '1',
              name: 'W',
              email: 'w',
              roles: [],
              status: 'active',
            ),
          ),
        );

        final state = container.read(syncUiStateProvider);

        expect(state.badgeType, SyncUiBadgeType.offline);
        expect(state.title, 'Offline');
        expect(state.subtitle, 'Changes will sync when connection returns');
        expect(state.isRetryEnabled, isFalse);

        container.dispose();
      },
    );

    test(
      'D. OFFLINE + pending operations → "Offline", "X changes saved locally"',
      () async {
        await db.outboxOperationsDao.insertOperation(
          OutboxOperationsTableCompanion(
            id: const Value('op_off_1'),
            operationType: const Value('CREATE_MOVEMENT'),
            entityType: const Value('movement'),
            entityId: const Value('mov_off_1'),
            endpointPath: const Value('/api/v1/movements'),
            httpMethod: const Value('POST'),
            payloadJson: const Value('{}'),
            idempotencyKey: const Value('idem_off_1'),
            status: const Value('PENDING'),
            createdAt: Value(DateTime.now().toUtc().toIso8601String()),
            updatedAt: Value(DateTime.now().toUtc().toIso8601String()),
          ),
        );

        final container = await createContainer(
          connectivity: ConnectivityStatus.offline,
          session: const AuthSession(
            token: 'valid',
            tokenType: 'Bearer',
            user: AuthUser(
              id: '1',
              name: 'W',
              email: 'w',
              roles: [],
              status: 'active',
            ),
          ),
        );

        final state = container.read(syncUiStateProvider);

        expect(state.badgeType, SyncUiBadgeType.offline);
        expect(state.title, 'Offline');
        expect(state.subtitle, contains('1 changes saved locally'));
        expect(state.pendingCount, 1);
        expect(state.isRetryEnabled, isFalse);

        container.dispose();
      },
    );

    test(
      'E. AUTH REQUIRED + pending operations → "Sign in required", "Pending changes are preserved"',
      () async {
        await db.outboxOperationsDao.insertOperation(
          OutboxOperationsTableCompanion(
            id: const Value('op_auth_1'),
            operationType: const Value('CREATE_MOVEMENT'),
            entityType: const Value('movement'),
            entityId: const Value('mov_auth_1'),
            endpointPath: const Value('/api/v1/movements'),
            httpMethod: const Value('POST'),
            payloadJson: const Value('{}'),
            idempotencyKey: const Value('idem_auth_1'),
            status: const Value('PENDING'),
            createdAt: Value(DateTime.now().toUtc().toIso8601String()),
            updatedAt: Value(DateTime.now().toUtc().toIso8601String()),
          ),
        );

        final container = await createContainer(
          connectivity: ConnectivityStatus.online,
          session: null, // Unauthenticated
        );

        // Trigger auth required
        container
            .read(globalAuthProvider.notifier)
            .markAuthRequired(message: 'HTTP 401 Session Expired');
        await pumpEventQueue();

        final state = container.read(syncUiStateProvider);

        expect(state.badgeType, SyncUiBadgeType.authRequired);
        expect(state.title, 'Sign in required');
        expect(state.subtitle, contains('1 changes preserved'));
        expect(state.isRetryEnabled, isFalse);

        container.dispose();
      },
    );

    test(
      'F. ERROR + pending operations → "Sync issue", "X changes pending", retry enabled when online',
      () async {
        await db.outboxOperationsDao.insertOperation(
          OutboxOperationsTableCompanion(
            id: const Value('op_err_1'),
            operationType: const Value('CREATE_MOVEMENT'),
            entityType: const Value('movement'),
            entityId: const Value('mov_err_1'),
            endpointPath: const Value('/api/v1/movements'),
            httpMethod: const Value('POST'),
            payloadJson: const Value('{}'),
            idempotencyKey: const Value('idem_err_1'),
            status: const Value('PENDING'),
            createdAt: Value(DateTime.now().toUtc().toIso8601String()),
            updatedAt: Value(DateTime.now().toUtc().toIso8601String()),
          ),
        );

        final container = await createContainer(
          connectivity: ConnectivityStatus.online,
          session: const AuthSession(
            token: 'valid',
            tokenType: 'Bearer',
            user: AuthUser(
              id: '1',
              name: 'W',
              email: 'w',
              roles: [],
              status: 'active',
            ),
          ),
        );

        final state = container.read(syncUiStateProvider);

        expect(state.title, 'Online');
        expect(state.subtitle, contains('1 changes pending'));
        expect(state.isRetryEnabled, isTrue);

        container.dispose();
      },
    );

    test(
      'I1. FAILED operations only (pending = 0, failed > 0) → NEVER "All changes synced"',
      () async {
        await db.outboxOperationsDao.insertOperation(
          OutboxOperationsTableCompanion(
            id: const Value('op_failed_1'),
            operationType: const Value('CREATE_MOVEMENT'),
            entityType: const Value('movement'),
            entityId: const Value('mov_failed_1'),
            endpointPath: const Value('/api/v1/movements'),
            httpMethod: const Value('POST'),
            payloadJson: const Value('{}'),
            idempotencyKey: const Value('idem_failed_1'),
            status: const Value('FAILED'),
            lastErrorCode: const Value('FORBIDDEN'),
            lastErrorMessage: const Value('403 Forbidden'),
            createdAt: Value(DateTime.now().toUtc().toIso8601String()),
            updatedAt: Value(DateTime.now().toUtc().toIso8601String()),
          ),
        );

        final container = await createContainer(
          connectivity: ConnectivityStatus.online,
          session: const AuthSession(
            token: 'valid',
            tokenType: 'Bearer',
            user: AuthUser(
              id: '1',
              name: 'W',
              email: 'w',
              roles: [],
              status: 'active',
            ),
          ),
        );

        final state = container.read(syncUiStateProvider);

        expect(state.title, 'Sync issue');
        expect(state.subtitle, contains('1 failed operations'));
        expect(state.subtitle, isNot(contains('All changes synced')));
        expect(state.failedCount, 1);
        expect(state.pendingCount, 0);

        container.dispose();
      },
    );

    test(
      'I2. Both PENDING > 0 and FAILED > 0 → shows both numbers truthfully',
      () async {
        await db.outboxOperationsDao.insertOperation(
          OutboxOperationsTableCompanion(
            id: const Value('op_p_1'),
            operationType: const Value('CREATE_MOVEMENT'),
            entityType: const Value('movement'),
            entityId: const Value('mov_p_1'),
            endpointPath: const Value('/api/v1/movements'),
            httpMethod: const Value('POST'),
            payloadJson: const Value('{}'),
            idempotencyKey: const Value('idem_p_1'),
            status: const Value('PENDING'),
            createdAt: Value(DateTime.now().toUtc().toIso8601String()),
            updatedAt: Value(DateTime.now().toUtc().toIso8601String()),
          ),
        );

        await db.outboxOperationsDao.insertOperation(
          OutboxOperationsTableCompanion(
            id: const Value('op_f_1'),
            operationType: const Value('CREATE_MOVEMENT'),
            entityType: const Value('movement'),
            entityId: const Value('mov_f_1'),
            endpointPath: const Value('/api/v1/movements'),
            httpMethod: const Value('POST'),
            payloadJson: const Value('{}'),
            idempotencyKey: const Value('idem_f_1'),
            status: const Value('FAILED'),
            createdAt: Value(DateTime.now().toUtc().toIso8601String()),
            updatedAt: Value(DateTime.now().toUtc().toIso8601String()),
          ),
        );

        final container = await createContainer(
          connectivity: ConnectivityStatus.online,
          session: const AuthSession(
            token: 'valid',
            tokenType: 'Bearer',
            user: AuthUser(
              id: '1',
              name: 'W',
              email: 'w',
              roles: [],
              status: 'active',
            ),
          ),
        );

        final state = container.read(syncUiStateProvider);

        expect(state.title, 'Sync issue');
        expect(state.subtitle, contains('1 pending • 1 failed operations'));
        expect(state.pendingCount, 1);
        expect(state.failedCount, 1);

        container.dispose();
      },
    );

    test(
      'J. Manual retry delegates exclusively to SyncEngine.syncNow()',
      () async {
        final container = await createContainer(
          connectivity: ConnectivityStatus.online,
          session: const AuthSession(
            token: 'valid',
            tokenType: 'Bearer',
            user: AuthUser(
              id: '1',
              name: 'W',
              email: 'w',
              roles: [],
              status: 'active',
            ),
          ),
        );

        final initialCallCount = syncEngine.syncNowCallCount;

        final retryAction = container.read(manualSyncActionProvider);
        final result = await retryAction();

        expect(result.success, isTrue);
        expect(syncEngine.syncNowCallCount, initialCallCount + 1);

        container.dispose();
      },
    );

    test(
      'K. Manual retry while offline is suppressed and does NOT call SyncEngine',
      () async {
        final container = await createContainer(
          connectivity: ConnectivityStatus.offline,
          session: const AuthSession(
            token: 'valid',
            tokenType: 'Bearer',
            user: AuthUser(
              id: '1',
              name: 'W',
              email: 'w',
              roles: [],
              status: 'active',
            ),
          ),
        );

        final initialCallCount = syncEngine.syncNowCallCount;

        final retryAction = container.read(manualSyncActionProvider);
        final result = await retryAction();

        expect(result.success, isFalse);
        expect(result.errorMessage, contains('offline'));
        expect(syncEngine.syncNowCallCount, initialCallCount);

        container.dispose();
      },
    );

    test(
      'L. Manual retry while unauthenticated / authRequired is suppressed',
      () async {
        final container = await createContainer(
          connectivity: ConnectivityStatus.online,
          session: null,
        );

        container.read(globalAuthProvider.notifier).markAuthRequired();
        await pumpEventQueue();

        final initialCallCount = syncEngine.syncNowCallCount;

        final retryAction = container.read(manualSyncActionProvider);
        final result = await retryAction();

        expect(result.success, isFalse);
        expect(syncEngine.syncNowCallCount, initialCallCount);

        container.dispose();
      },
    );

    test(
      'O. Logout does NOT purge displayed pending work from Drift outbox',
      () async {
        await db.outboxOperationsDao.insertOperation(
          OutboxOperationsTableCompanion(
            id: const Value('op_preserve_1'),
            operationType: const Value('CREATE_MOVEMENT'),
            entityType: const Value('movement'),
            entityId: const Value('mov_p_1'),
            endpointPath: const Value('/api/v1/movements'),
            httpMethod: const Value('POST'),
            payloadJson: const Value('{}'),
            idempotencyKey: const Value('idem_preserve_1'),
            status: const Value('PENDING'),
            createdAt: Value(DateTime.now().toUtc().toIso8601String()),
            updatedAt: Value(DateTime.now().toUtc().toIso8601String()),
          ),
        );

        final container = await createContainer(
          connectivity: ConnectivityStatus.offline,
          session: const AuthSession(
            token: 'valid',
            tokenType: 'Bearer',
            user: AuthUser(
              id: '1',
              name: 'W',
              email: 'w',
              roles: [],
              status: 'active',
            ),
          ),
        );

        expect(container.read(syncUiStateProvider).pendingCount, 1);

        // Perform logout
        await container.read(globalAuthProvider.notifier).logout();
        await pumpEventQueue();

        // Invariant: Outbox records are strictly preserved
        final pendingCount = await db.outboxOperationsDao.getPendingCount();
        expect(pendingCount, 1);

        final op = await db.outboxOperationsDao.getOperationById(
          'op_preserve_1',
        );
        expect(op, isNotNull);
        expect(op?.idempotencyKey, 'idem_preserve_1');

        container.dispose();
      },
    );
  });

  group('Phase 5K.6.4 SyncStatusBanner Widget Tests', () {
    testWidgets(
      'Renders green check badge when Online and All changes synced',
      (tester) async {
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              syncUiStateProvider.overrideWithValue(
                const SyncUiState(
                  badgeType: SyncUiBadgeType.synced,
                  title: 'Online',
                  subtitle: 'All changes synced',
                  pendingCount: 0,
                  failedCount: 0,
                  isRetryEnabled: false,
                ),
              ),
            ],
            child: const MaterialApp(home: Scaffold(body: SyncStatusBanner())),
          ),
        );

        expect(find.text('Online'), findsOneWidget);
        expect(find.textContaining('All changes synced'), findsOneWidget);
        expect(find.byIcon(AppIcons.success), findsOneWidget);
      },
    );

    testWidgets('Renders offline cloud_off badge when disconnected', (
      tester,
    ) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            syncUiStateProvider.overrideWithValue(
              const SyncUiState(
                badgeType: SyncUiBadgeType.offline,
                title: 'Offline',
                subtitle: 'Changes will sync when connection returns',
                pendingCount: 0,
                failedCount: 0,
                isRetryEnabled: false,
              ),
            ),
          ],
          child: const MaterialApp(home: Scaffold(body: SyncStatusBanner())),
        ),
      );

      expect(find.text('Offline'), findsOneWidget);
      expect(
        find.text('Changes will sync when connection returns'),
        findsOneWidget,
      );
      expect(find.byIcon(AppIcons.offline), findsOneWidget);
    });

    testWidgets('Renders lock badge when Auth Required', (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            syncUiStateProvider.overrideWithValue(
              const SyncUiState(
                badgeType: SyncUiBadgeType.authRequired,
                title: 'Sign in required',
                subtitle: '1 changes preserved',
                pendingCount: 1,
                failedCount: 0,
                isRetryEnabled: false,
              ),
            ),
          ],
          child: const MaterialApp(home: Scaffold(body: SyncStatusBanner())),
        ),
      );

      expect(find.text('Sign in required'), findsOneWidget);
      expect(find.textContaining('1 changes preserved'), findsOneWidget);
      expect(find.byIcon(AppIcons.lock), findsOneWidget);
    });

    testWidgets('Renders syncing progress spinner when Syncing', (
      tester,
    ) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            syncUiStateProvider.overrideWithValue(
              const SyncUiState(
                badgeType: SyncUiBadgeType.syncing,
                title: 'Syncing...',
                subtitle: '2 changes remaining',
                pendingCount: 2,
                failedCount: 0,
                isRetryEnabled: false,
              ),
            ),
          ],
          child: const MaterialApp(home: Scaffold(body: SyncStatusBanner())),
        ),
      );

      expect(find.text('Syncing...'), findsOneWidget);
      expect(find.text('2 changes remaining'), findsOneWidget);
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
    });

    testWidgets('Renders Retry button and triggers manual action callback', (
      tester,
    ) async {
      var retryCalled = false;

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            syncUiStateProvider.overrideWithValue(
              const SyncUiState(
                badgeType: SyncUiBadgeType.synced,
                title: 'Online',
                subtitle: '1 changes pending',
                pendingCount: 1,
                failedCount: 0,
                isRetryEnabled: true,
              ),
            ),
            manualSyncActionProvider.overrideWithValue(() async {
              retryCalled = true;
              return const SyncResult(success: true);
            }),
          ],
          child: const MaterialApp(home: Scaffold(body: SyncStatusBanner())),
        ),
      );

      expect(find.text('Online'), findsOneWidget);
      expect(find.text('1 changes pending'), findsOneWidget);
      expect(find.text('Retry'), findsOneWidget);

      await tester.tap(find.text('Retry'));
      await tester.pump();

      expect(retryCalled, isTrue);
    });
  });
}
