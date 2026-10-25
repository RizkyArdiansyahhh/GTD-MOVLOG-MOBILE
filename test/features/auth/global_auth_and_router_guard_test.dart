import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:gtd_mobile_app/core/database/app_database.dart';
import 'package:gtd_mobile_app/core/database/database_provider.dart';
import 'package:gtd_mobile_app/core/network/api_client.dart';
import 'package:gtd_mobile_app/core/network/api_exception.dart';
import 'package:gtd_mobile_app/core/router/app_router.dart';
import 'package:gtd_mobile_app/core/sync/outbox_processor.dart';
import 'package:gtd_mobile_app/core/sync/sync_engine.dart';
import 'package:gtd_mobile_app/core/sync/sync_providers.dart';
import 'package:gtd_mobile_app/core/sync/sync_types.dart';
import 'package:gtd_mobile_app/features/auth/data/datasources/secure_token_storage.dart';
import 'package:gtd_mobile_app/features/auth/data/repositories/offline_auth_repository.dart';
import 'package:gtd_mobile_app/features/auth/domain/entities/auth_session.dart';
import 'package:gtd_mobile_app/features/auth/domain/entities/auth_state.dart';
import 'package:gtd_mobile_app/features/auth/domain/entities/auth_user.dart';
import 'package:gtd_mobile_app/features/auth/domain/repositories/auth_repository.dart';
import 'package:gtd_mobile_app/features/auth/presentation/providers/auth_providers.dart';

// ---------------------------------------------------------------------------
// Fake repository (pure Dart, no Flutter platform channels)
// ---------------------------------------------------------------------------

class FakeControllableAuthRepository implements AuthRepository {
  AuthSession? storedSession;
  bool shouldFailRestore = false;
  bool shouldFailLogoutWithNetwork = false;
  String? loginFailureMessage;
  int? loginFailureCode;

  @override
  Future<AuthSession?> restoreSession() async {
    if (shouldFailRestore) {
      throw Exception('Secure storage hardware exception');
    }
    return storedSession;
  }

  @override
  Future<AuthSession> login(
    String email,
    String password, {
    String? deviceName,
  }) async {
    if (loginFailureCode != null) {
      throw ApiException(
        statusCode: loginFailureCode!,
        message: loginFailureMessage ?? 'Login failed',
      );
    }
    final session = AuthSession(
      token: 'token_login_success',
      tokenType: 'Bearer',
      user: AuthUser(
        id: 'user_login_1',
        name: 'Login User',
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
    throw const ApiException(statusCode: 401, message: 'Unauthenticated.');
  }

  @override
  Future<void> logout() async {
    if (shouldFailLogoutWithNetwork) {
      throw const ApiException(
        statusCode: 0,
        message: 'Network unreachable',
        isNetworkError: true,
      );
    }
    storedSession = null;
  }
}

// ---------------------------------------------------------------------------
// Helper: build minimal GoRouterState for redirect tests
// ---------------------------------------------------------------------------

/// Build a minimal [GoRouterState] that satisfies the go_router 14 constructor.
/// Only [matchedLocation] and [uri] are read by [appRouterRedirect].
GoRouterState _makeState(String path) {
  return GoRouterState(
    const _NullRouteConfiguration(),
    uri: Uri.parse(path),
    matchedLocation: Uri.parse(path).path,
    fullPath: Uri.parse(path).path,
    pathParameters: const {},
    pageKey: const ValueKey<String>('test-page-key'),
  );
}

/// Minimal stub of [RouteConfiguration] that satisfies the const constructor.
final class _NullRouteConfiguration implements RouteConfiguration {
  const _NullRouteConfiguration();

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

// ---------------------------------------------------------------------------
// Test main
// ---------------------------------------------------------------------------

void main() {
  // -------------------------------------------------------------------------
  group('A. Startup & Session Restoration', () {
    test('A1. No stored token → unauthenticated', () async {
      final fakeRepo = FakeControllableAuthRepository();
      final notifier = GlobalAuthNotifier(fakeRepo);
      await pumpEventQueue();

      expect(notifier.state.status, AuthStatus.unauthenticated);
      expect(notifier.state.isAuthenticated, isFalse);
      expect(notifier.state.user, isNull);
    });

    test(
      'A2. Stored token/user → authenticated & onAuthenticated hook fired',
      () async {
        final fakeRepo = FakeControllableAuthRepository();
        fakeRepo.storedSession = const AuthSession(
          token: 'persisted_token_123',
          tokenType: 'Bearer',
          user: AuthUser(
            id: 'user_01',
            name: 'Budi Santoso',
            email: 'budi@example.com',
            roles: ['field-worker'],
            status: 'active',
          ),
        );

        bool hookCalled = false;
        final notifier = GlobalAuthNotifier(
          fakeRepo,
          onAuthenticated: () => hookCalled = true,
        );
        await pumpEventQueue();

        expect(notifier.state.status, AuthStatus.authenticated);
        expect(notifier.state.user?.name, 'Budi Santoso');
        expect(notifier.state.session?.token, 'persisted_token_123');
        expect(hookCalled, isTrue);
      },
    );

    test(
      'A3. Storage restore failure → unauthenticated (does not crash)',
      () async {
        final fakeRepo = FakeControllableAuthRepository();
        fakeRepo.shouldFailRestore = true;

        final notifier = GlobalAuthNotifier(fakeRepo);
        await pumpEventQueue();

        expect(notifier.state.status, AuthStatus.unauthenticated);
        expect(notifier.state.isAuthenticated, isFalse);
      },
    );
  });

  // -------------------------------------------------------------------------
  group('B. GoRouter Authentication Guards (appRouterRedirect)', () {
    const AuthSession validSession = AuthSession(
      token: 'tok',
      tokenType: 'Bearer',
      user: AuthUser(
        id: 'u1',
        name: 'U',
        email: 'u@gtd.com',
        roles: [],
        status: 'active',
      ),
    );
    const GlobalAuthState authenticated = GlobalAuthState.authenticated(
      validSession,
    );

    test('B1. Unauthenticated on /dashboard → /login?redirect=...', () {
      final redirect = appRouterRedirect(
        const GlobalAuthState.unauthenticated(),
        _makeState('/dashboard'),
      );
      expect(redirect, '/login?redirect=%2Fdashboard');
    });

    test(
      'B2. Unauthenticated on /assignments/asg-001 → preserves destination',
      () {
        final redirect = appRouterRedirect(
          const GlobalAuthState.unauthenticated(),
          _makeState('/assignments/asg-001'),
        );
        expect(redirect, '/login?redirect=%2Fassignments%2Fasg-001');
      },
    );

    test('B3. Authenticated on /dashboard → null (access allowed)', () {
      final redirect = appRouterRedirect(
        authenticated,
        _makeState('/dashboard'),
      );
      expect(redirect, isNull);
    });

    test('B4. Authenticated on /login → redirects to /dashboard', () {
      final redirect = appRouterRedirect(authenticated, _makeState('/login'));
      expect(redirect, '/dashboard');
    });

    test(
      'B5. Authenticated on /login?redirect=/assignments/asg-789 → redirects to intended target',
      () {
        final redirect = appRouterRedirect(
          authenticated,
          _makeState('/login?redirect=/assignments/asg-789'),
        );
        expect(redirect, '/assignments/asg-789');
      },
    );

    test(
      'B6. Initializing state on / (splash) → null (no premature redirect)',
      () {
        final redirect = appRouterRedirect(
          const GlobalAuthState.initializing(),
          _makeState('/'),
        );
        expect(redirect, isNull);
      },
    );

    test(
      'B7. Initializing state on /dashboard → redirects to / (wait for session restore)',
      () {
        final redirect = appRouterRedirect(
          const GlobalAuthState.initializing(),
          _makeState('/dashboard'),
        );
        expect(redirect, '/');
      },
    );

    test('B8. No redirect loop: unauthenticated on /login → null', () {
      final redirect = appRouterRedirect(
        const GlobalAuthState.unauthenticated(),
        _makeState('/login'),
      );
      expect(redirect, isNull);
    });

    test(
      'B9. authRequired on /assignments → redirects to /login?redirect=...',
      () {
        final redirect = appRouterRedirect(
          const GlobalAuthState.authRequired(),
          _makeState('/assignments'),
        );
        expect(redirect, '/login?redirect=%2Fassignments');
      },
    );

    test('B10. authRequired on /login → null (stays on login, no loop)', () {
      final redirect = appRouterRedirect(
        const GlobalAuthState.authRequired(),
        _makeState('/login'),
      );
      expect(redirect, isNull);
    });
  });

  // -------------------------------------------------------------------------
  group('C. Login State Transitions', () {
    test(
      'C1. Successful login → authenticated & onAuthenticated hook invoked',
      () async {
        final fakeRepo = FakeControllableAuthRepository();
        bool hookInvoked = false;

        final notifier = GlobalAuthNotifier(
          fakeRepo,
          onAuthenticated: () => hookInvoked = true,
        );
        await pumpEventQueue();

        expect(notifier.state.status, AuthStatus.unauthenticated);

        final session = await notifier.login(
          'worker@example.com',
          'ValidPass123',
        );

        expect(notifier.state.status, AuthStatus.authenticated);
        expect(notifier.state.user?.email, 'worker@example.com');
        expect(session.token, 'token_login_success');
        expect(hookInvoked, isTrue);
      },
    );

    test(
      'C2. Invalid credentials → ApiException(422) propagated, state stays unauthenticated',
      () async {
        final fakeRepo = FakeControllableAuthRepository()
          ..loginFailureCode = 422
          ..loginFailureMessage = 'The provided credentials are incorrect.';

        final notifier = GlobalAuthNotifier(fakeRepo);
        await pumpEventQueue();

        await expectLater(
          () => notifier.login('bad@example.com', 'wrongpassword'),
          throwsA(
            isA<ApiException>()
                .having((e) => e.statusCode, 'statusCode', 422)
                .having(
                  (e) => e.message,
                  'message',
                  'The provided credentials are incorrect.',
                ),
          ),
        );

        expect(notifier.state.status, AuthStatus.unauthenticated);
      },
    );

    test(
      'C3. Inactive account → ApiException(422) with account-disabled message preserved',
      () async {
        const inactiveMsg =
            'Akun Anda saat ini dinonaktifkan. Silakan hubungi Administrator untuk informasi lebih lanjut.';

        final fakeRepo = FakeControllableAuthRepository()
          ..loginFailureCode = 422
          ..loginFailureMessage = inactiveMsg;

        final notifier = GlobalAuthNotifier(fakeRepo);
        await pumpEventQueue();

        await expectLater(
          () => notifier.login('inactive@example.com', 'password'),
          throwsA(
            isA<ApiException>()
                .having((e) => e.statusCode, 'statusCode', 422)
                .having((e) => e.message, 'message', inactiveMsg),
          ),
        );

        expect(notifier.state.status, AuthStatus.unauthenticated);
      },
    );
  });

  // -------------------------------------------------------------------------
  group('D. Logout', () {
    test(
      'D1. Successful logout → unauthenticated, token cleared from storage & ApiClient',
      () async {
        final storage = InMemorySecureTokenStorage();
        await storage.writeToken('active_token');
        await storage.writeUser(
          const AuthUser(
            id: 'u1',
            name: 'User 1',
            email: 'u1@gtd.com',
            roles: ['field-worker'],
            status: 'active',
          ),
        );

        final apiClient = ApiClient(initialToken: 'active_token');
        final repo = OfflineAuthRepository(
          apiClient: apiClient,
          storage: storage,
        );

        final notifier = GlobalAuthNotifier(repo);
        await pumpEventQueue();

        expect(notifier.state.status, AuthStatus.authenticated);
        expect(apiClient.authToken, 'active_token');

        await notifier.logout();

        expect(notifier.state.status, AuthStatus.unauthenticated);
        expect(notifier.state.isAuthenticated, isFalse);
        expect(apiClient.authToken, isNull);
        expect(await storage.readToken(), isNull);
      },
    );

    test(
      'D2. Network failure during logout → still transitions to unauthenticated',
      () async {
        final fakeRepo = FakeControllableAuthRepository()
          ..shouldFailLogoutWithNetwork = true
          ..storedSession = const AuthSession(
            token: 'tok',
            tokenType: 'Bearer',
            user: AuthUser(
              id: 'u1',
              name: 'U1',
              email: 'u@gtd.com',
              roles: [],
              status: 'active',
            ),
          );

        final notifier = GlobalAuthNotifier(fakeRepo);
        await pumpEventQueue();

        expect(notifier.state.status, AuthStatus.authenticated);

        // Must complete without throwing, regardless of network error
        await notifier.logout();

        expect(notifier.state.status, AuthStatus.unauthenticated);
      },
    );

    test(
      'D3. Logout MUST NOT delete pending SQLite outbox operations',
      () async {
        final db = AppDatabase(
          NativeDatabase.memory(
            setup: (raw) => raw.execute('PRAGMA foreign_keys = ON;'),
          ),
        );

        // Seed a PENDING outbox entry before logout
        await db.outboxOperationsDao.insertOperation(
          OutboxOperationsTableCompanion(
            id: const Value('op_logout_safe_1'),
            operationType: const Value('CREATE_MOVEMENT'),
            entityType: const Value('movement'),
            entityId: const Value('mov_logout_safe_1'),
            endpointPath: const Value(
              '/api/v1/sessions/s1/checkpoints/c1/movements',
            ),
            httpMethod: const Value('POST'),
            payloadJson: const Value(
              '{"movement_name": "Tongkang Tetap Aman"}',
            ),
            idempotencyKey: const Value('idem_logout_safe_1'),
            status: const Value('PENDING'),
            createdAt: Value(DateTime.now().toUtc().toIso8601String()),
            updatedAt: Value(DateTime.now().toUtc().toIso8601String()),
          ),
        );

        final storage = InMemorySecureTokenStorage();
        await storage.writeToken('user_token');
        final apiClient = ApiClient(initialToken: 'user_token');
        final repo = OfflineAuthRepository(
          apiClient: apiClient,
          storage: storage,
        );

        final notifier = GlobalAuthNotifier(repo);
        await pumpEventQueue();

        await notifier.logout();

        expect(apiClient.authToken, isNull);
        expect(notifier.state.status, AuthStatus.unauthenticated);

        // CRITICAL: outbox operation must be untouched
        final op = await db.outboxOperationsDao.getOperationById(
          'op_logout_safe_1',
        );
        expect(op, isNotNull, reason: 'Outbox operation must survive logout');
        expect(op?.id, 'op_logout_safe_1');
        expect(op?.status, 'PENDING');
        expect(op?.payloadJson, '{"movement_name": "Tongkang Tetap Aman"}');

        await db.close();
      },
    );
  });

  // -------------------------------------------------------------------------
  group('E. 401 Session Expiry & Sync Resume', () {
    test(
      'E1. markAuthRequired → authRequired state, router redirects to /login',
      () {
        final fakeRepo = FakeControllableAuthRepository();
        final notifier = GlobalAuthNotifier(fakeRepo);

        notifier.markAuthRequired(
          message: 'Session expired. Please log in again.',
        );

        expect(notifier.state.status, AuthStatus.authRequired);
        expect(notifier.state.isAuthRequired, isTrue);
        expect(
          notifier.state.errorMessage,
          'Session expired. Please log in again.',
        );

        final redirect = appRouterRedirect(
          notifier.state,
          _makeState('/assignments'),
        );
        expect(redirect, '/login?redirect=%2Fassignments');
      },
    );

    test(
      'E2. Outbox PENDING rows survive 401 expiry and remain intact after re-login',
      () async {
        final db = AppDatabase(
          NativeDatabase.memory(
            setup: (raw) => raw.execute('PRAGMA foreign_keys = ON;'),
          ),
        );

        // Seed a PENDING outbox entry
        await db.outboxOperationsDao.insertOperation(
          OutboxOperationsTableCompanion(
            id: const Value('op_sync_resume_1'),
            operationType: const Value('CREATE_MOVEMENT'),
            entityType: const Value('movement'),
            entityId: const Value('mov_resume_1'),
            endpointPath: const Value(
              '/api/v1/sessions/s1/checkpoints/c1/movements',
            ),
            httpMethod: const Value('POST'),
            payloadJson: const Value('{"name": "Resumed Movement"}'),
            idempotencyKey: const Value('idem_resumed_key_99'),
            status: const Value('PENDING'),
            createdAt: Value(DateTime.now().toUtc().toIso8601String()),
            updatedAt: Value(DateTime.now().toUtc().toIso8601String()),
          ),
        );

        final storage = InMemorySecureTokenStorage();
        final apiClient = ApiClient(initialToken: 'initial_token');
        final repo = OfflineAuthRepository(
          apiClient: apiClient,
          storage: storage,
        );

        // Override with no-op processor so syncEngine.resume() doesn't hit DB after close
        final noOpProcessor = _NoOpOutboxProcessor(
          db: db,
          apiClient: apiClient,
        );

        final container = ProviderContainer(
          overrides: [
            appDatabaseProvider.overrideWithValue(db),
            apiClientProvider.overrideWithValue(apiClient),
            secureTokenStorageProvider.overrideWithValue(storage),
            authRepositoryProvider.overrideWithValue(repo),
            outboxProcessorProvider.overrideWithValue(noOpProcessor),
          ],
        );

        await pumpEventQueue();

        final globalAuthNotifier = container.read(globalAuthProvider.notifier);
        await pumpEventQueue();

        // 1. Trigger 401
        globalAuthNotifier.markAuthRequired(message: 'HTTP 401: Unauthorized');
        expect(
          container.read(globalAuthProvider).status,
          AuthStatus.authRequired,
        );

        // Outbox must remain PENDING during session expiry
        final opDuringExpiry = await db.outboxOperationsDao.getOperationById(
          'op_sync_resume_1',
        );
        expect(opDuringExpiry?.status, 'PENDING');
        expect(opDuringExpiry?.idempotencyKey, 'idem_resumed_key_99');

        // 2. Re-login (simulate new session)
        globalAuthNotifier.updateSession(
          const AuthSession(
            token: 'new_fresh_token',
            tokenType: 'Bearer',
            user: AuthUser(
              id: 'u_renewed',
              name: 'Renewed User',
              email: 'renewed@gtd.com',
              roles: ['field-worker'],
              status: 'active',
            ),
          ),
        );

        await pumpEventQueue();

        expect(
          container.read(globalAuthProvider).status,
          AuthStatus.authenticated,
        );

        // Outbox row must remain intact AFTER re-login with original idempotency key
        final opAfterRelogin = await db.outboxOperationsDao.getOperationById(
          'op_sync_resume_1',
        );
        expect(opAfterRelogin?.status, 'PENDING');
        expect(opAfterRelogin?.idempotencyKey, 'idem_resumed_key_99');

        container.dispose();
        await db.close();
      },
    );

    test(
      'E3. SyncEngine authRequired state propagates to GlobalAuthNotifier via stream listener',
      () async {
        // Verify the core integration: when SyncEngine emits authRequired,
        // a listener wired to GlobalAuthNotifier.markAuthRequired() reacts.
        // We test this by direct stream subscription (same logic as globalAuthProvider uses).

        final fakeRepo = FakeControllableAuthRepository();
        fakeRepo.storedSession = const AuthSession(
          token: 'valid_token',
          tokenType: 'Bearer',
          user: AuthUser(
            id: 'u1',
            name: 'Worker',
            email: 'w@gtd.com',
            roles: ['field-worker'],
            status: 'active',
          ),
        );

        final notifier = GlobalAuthNotifier(fakeRepo);
        await pumpEventQueue();

        expect(notifier.state.status, AuthStatus.authenticated);

        // Wire a stream subscription like globalAuthProvider does
        final db = AppDatabase(
          NativeDatabase.memory(
            setup: (raw) => raw.execute('PRAGMA foreign_keys = ON;'),
          ),
        );
        final apiClient = ApiClient(initialToken: 'valid_token');
        final fakeProcessor = _AuthRequiredOutboxProcessor(
          db: db,
          apiClient: apiClient,
        );
        final syncEngine = SyncEngine(
          outboxProcessor: fakeProcessor,
          db: db,
          apiClient: apiClient,
        );

        // Wire listener — same pattern as globalAuthProvider
        final sub = syncEngine.stateStream.listen((syncState) {
          if (syncState.status == SyncStatus.authRequired) {
            notifier.markAuthRequired(
              message:
                  syncState.lastError ??
                  'Session expired. Please log in again.',
            );
          }
        });

        // Seed outbox entry
        await db.outboxOperationsDao.insertOperation(
          OutboxOperationsTableCompanion(
            id: const Value('op_e3'),
            operationType: const Value('CREATE_MOVEMENT'),
            entityType: const Value('movement'),
            entityId: const Value('mov_e3'),
            endpointPath: const Value(
              '/api/v1/sessions/s/checkpoints/c/movements',
            ),
            httpMethod: const Value('POST'),
            payloadJson: const Value('{"name":"E3"}'),
            idempotencyKey: const Value('idem_e3'),
            status: const Value('PENDING'),
            createdAt: Value(DateTime.now().toUtc().toIso8601String()),
            updatedAt: Value(DateTime.now().toUtc().toIso8601String()),
          ),
        );

        // Trigger sync: fakeProcessor returns isAuthRequired = true
        await syncEngine.syncNow();

        // Allow stream event to propagate
        for (var i = 0; i < 5; i++) {
          await pumpEventQueue();
        }

        expect(notifier.state.status, AuthStatus.authRequired);
        expect(notifier.state.errorMessage, contains('401'));

        // Outbox entry must remain intact
        final op = await db.outboxOperationsDao.getOperationById('op_e3');
        expect(op?.status, 'PENDING');

        await sub.cancel();
        syncEngine.dispose();
        await db.close();
      },
    );
  });
}

/// Fake OutboxProcessor that always returns an auth-required failure result.
class _AuthRequiredOutboxProcessor extends OutboxProcessor {
  _AuthRequiredOutboxProcessor({required super.db, required super.apiClient});

  @override
  Future<SyncResult> processOutbox() async {
    return const SyncResult(
      success: false,
      isAuthRequired: true,
      errorMessage: 'HTTP 401: Token has expired.',
    );
  }
}

/// Fake OutboxProcessor that does nothing — used to prevent real sync from
/// running against an in-memory Drift DB after the test closes it.
class _NoOpOutboxProcessor extends OutboxProcessor {
  _NoOpOutboxProcessor({required super.db, required super.apiClient});

  @override
  Future<SyncResult> processOutbox() async {
    return const SyncResult(success: true);
  }
}
