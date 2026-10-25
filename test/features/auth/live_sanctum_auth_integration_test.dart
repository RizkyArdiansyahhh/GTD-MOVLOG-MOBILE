import 'dart:convert';
import 'package:dio/dio.dart';
import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gtd_mobile_app/core/database/app_database.dart';
import 'package:gtd_mobile_app/core/network/api_client.dart';
import 'package:gtd_mobile_app/core/network/api_exception.dart';
import 'package:gtd_mobile_app/core/sync/outbox_processor.dart';
import 'package:gtd_mobile_app/features/auth/data/datasources/secure_token_storage.dart';
import 'package:gtd_mobile_app/features/auth/data/repositories/offline_auth_repository.dart';
import 'package:gtd_mobile_app/features/auth/domain/entities/auth_user.dart';

/// Clean in-memory HTTP adapter for simulating live Laravel Sanctum API responses.
class SanctumMockHttpAdapter implements HttpClientAdapter {
  SanctumMockHttpAdapter(this.handler);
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
  late InMemorySecureTokenStorage secureStorage;
  late OfflineAuthRepository authRepo;
  late AppDatabase db;
  late Future<ResponseBody> Function(RequestOptions options) httpHandler;

  setUp(() {
    secureStorage = InMemorySecureTokenStorage();
    dio = Dio(BaseOptions(baseUrl: ApiClient.defaultBaseUrl));
    dio.httpClientAdapter = SanctumMockHttpAdapter((options) async {
      return httpHandler(options);
    });
    apiClient = ApiClient(dio: dio);
    authRepo = OfflineAuthRepository(
      apiClient: apiClient,
      storage: secureStorage,
    );
    db = AppDatabase(
      NativeDatabase.memory(
        setup: (rawDb) => rawDb.execute('PRAGMA foreign_keys = ON;'),
      ),
    );
  });

  tearDown(() async {
    await db.close();
  });

  group('Phase 5L.2 — Live Laravel Sanctum Authentication Tests', () {
    test(
      '1. Successful real-login parses Sanctum envelope, persists token/user, and wires ApiClient',
      () async {
        httpHandler = (options) async {
          expect(options.path, '/auth/login');
          expect(options.method, 'POST');
          final body = options.data as Map<String, dynamic>;
          expect(body['email'], 'fieldworker@lms.local');
          expect(body['password'], 'Admin@1234');
          expect(body['device_name'], 'gtd-mobile-app');

          // Real Laravel Sanctum response structure from AuthController & UserResource
          return ResponseBody.fromString(
            jsonEncode({
              'success': true,
              'message': 'Login successful.',
              'data': {
                'token': '42|laravel_sanctum_plain_text_token_hash',
                'token_type': 'Bearer',
                'user': {
                  'id': '01J6ABCDEF1234567890',
                  'name': 'Budi Santoso',
                  'email': 'fieldworker@lms.local',
                  'status': 'active',
                  'status_label': 'Aktif',
                  'phone': '+62 812 3456 7890',
                  'avatar_url': null,
                  'roles': ['field-worker'],
                  'permissions': ['reports.create', 'reports.view'],
                  'created_at': '2026-09-01T00:00:00.000000Z',
                  'updated_at': '2026-09-01T00:00:00.000000Z',
                },
              },
            }),
            200,
            headers: {
              'content-type': ['application/json'],
            },
          );
        };

        final session = await authRepo.login(
          'fieldworker@lms.local',
          'Admin@1234',
        );

        // 1. Verify entity mapping
        expect(session.token, '42|laravel_sanctum_plain_text_token_hash');
        expect(session.tokenType, 'Bearer');
        expect(session.user.id, '01J6ABCDEF1234567890');
        expect(session.user.name, 'Budi Santoso');
        expect(session.user.email, 'fieldworker@lms.local');
        expect(session.user.roles, contains('field-worker'));
        expect(session.user.isActive, isTrue);

        // 2. Verify SecureTokenStorage persistence
        expect(
          await secureStorage.readToken(),
          '42|laravel_sanctum_plain_text_token_hash',
        );
        final storedUser = await secureStorage.readUser();
        expect(storedUser?.id, '01J6ABCDEF1234567890');
        expect(storedUser?.email, 'fieldworker@lms.local');

        // 3. Verify ApiClient has received the token
        expect(apiClient.authToken, '42|laravel_sanctum_plain_text_token_hash');
      },
    );

    test(
      '2. Invalid credentials returns HTTP 422 with Laravel validation message',
      () async {
        httpHandler = (options) async {
          return ResponseBody.fromString(
            jsonEncode({
              'message': 'The provided credentials are incorrect.',
              'errors': {
                'email': ['The provided credentials are incorrect.'],
              },
            }),
            422,
            headers: {
              'content-type': ['application/json'],
            },
          );
        };

        expect(
          () => authRepo.login('fieldworker@lms.local', 'WrongPassword'),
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

        expect(await secureStorage.readToken(), isNull);
        expect(apiClient.authToken, isNull);
      },
    );

    test(
      '3. Inactive account returns HTTP 422 with deactivation warning',
      () async {
        const deactiveMsg =
            'Your account is currently deactivated. Please contact an Administrator for further information.';

        httpHandler = (options) async {
          return ResponseBody.fromString(
            jsonEncode({
              'message': deactiveMsg,
              'errors': {
                'email': [deactiveMsg],
              },
            }),
            422,
            headers: {
              'content-type': ['application/json'],
            },
          );
        };

        expect(
          () => authRepo.login('inactive@lms.local', 'Admin@1234'),
          throwsA(
            isA<ApiException>()
                .having((e) => e.statusCode, 'statusCode', 422)
                .having((e) => e.message, 'message', deactiveMsg),
          ),
        );

        expect(await secureStorage.readToken(), isNull);
        expect(apiClient.authToken, isNull);
      },
    );

    test('4. Validation error on malformed email returns HTTP 422', () async {
      httpHandler = (options) async {
        return ResponseBody.fromString(
          jsonEncode({
            'message': 'The email field must be a valid email address.',
            'errors': {
              'email': ['The email field must be a valid email address.'],
            },
          }),
          422,
          headers: {
            'content-type': ['application/json'],
          },
        );
      };

      expect(
        () => authRepo.login('not-an-email', 'Admin@1234'),
        throwsA(
          isA<ApiException>()
              .having((e) => e.statusCode, 'statusCode', 422)
              .having(
                (e) => e.message,
                'message',
                'The email field must be a valid email address.',
              ),
        ),
      );
    });

    test(
      '5. Network connection error during login throws network ApiException without storing token',
      () async {
        httpHandler = (options) async {
          throw DioException(
            requestOptions: options,
            error: 'Connection refused',
            type: DioExceptionType.connectionError,
          );
        };

        expect(
          () => authRepo.login('fieldworker@lms.local', 'Admin@1234'),
          throwsA(
            isA<ApiException>().having(
              (e) => e.isNetworkError,
              'isNetworkError',
              isTrue,
            ),
          ),
        );

        expect(await secureStorage.readToken(), isNull);
        expect(apiClient.authToken, isNull);
      },
    );

    test(
      '6. Token restoration on app startup configures ApiClient with Bearer token',
      () async {
        await secureStorage.writeToken('saved_sanctum_token_abc');
        await secureStorage.writeUser(
          const AuthUser(
            id: 'u_cached_1',
            name: 'Budi Santoso',
            email: 'fieldworker@lms.local',
            roles: ['field-worker'],
            status: 'active',
          ),
        );

        final session = await authRepo.restoreSession();

        expect(session, isNotNull);
        expect(session!.token, 'saved_sanctum_token_abc');
        expect(session.user.name, 'Budi Santoso');
        expect(apiClient.authToken, 'saved_sanctum_token_abc');
      },
    );

    test(
      '7. ApiClient automatically injects Authorization Bearer header for all authenticated calls',
      () async {
        apiClient.setAuthToken('sanctum_authenticated_token_99');

        httpHandler = (options) async {
          expect(
            options.headers['Authorization'],
            'Bearer sanctum_authenticated_token_99',
          );
          return ResponseBody.fromString(
            jsonEncode({
              'success': true,
              'data': {'status': 'ok'},
            }),
            200,
            headers: {
              'content-type': ['application/json'],
            },
          );
        };

        final response = await apiClient.get<Map<String, dynamic>>(
          '/test/protected',
        );
        expect(response.success, isTrue);
      },
    );

    test(
      '8. HTTP 401 unauthenticated response causes OutboxProcessor to mark isAuthRequired and pause sync',
      () async {
        apiClient.setAuthToken('expired_token_123');

        // Seed a pending outbox operation in Drift SQLite
        await db.outboxOperationsDao.insertOperation(
          OutboxOperationsTableCompanion(
            id: const Value('op_auth_401_test'),
            operationType: const Value('CREATE_MOVEMENT'),
            entityType: const Value('movement'),
            entityId: const Value('mov_test_1'),
            endpointPath: const Value(
              '/api/v1/sessions/s1/checkpoints/c1/movements',
            ),
            httpMethod: const Value('POST'),
            payloadJson: const Value('{"movement_name":"Tongkang Alpha"}'),
            idempotencyKey: const Value('idem_401_test_key'),
            status: const Value('PENDING'),
            createdAt: Value(DateTime.now().toUtc().toIso8601String()),
            updatedAt: Value(DateTime.now().toUtc().toIso8601String()),
          ),
        );

        httpHandler = (options) async {
          return ResponseBody.fromString(
            jsonEncode({'message': 'Unauthenticated.'}),
            401,
            headers: {
              'content-type': ['application/json'],
            },
          );
        };

        final processor = OutboxProcessor(db: db, apiClient: apiClient);
        final result = await processor.processOutbox();

        // 1. Result must indicate auth is required
        expect(result.isAuthRequired, isTrue);
        expect(result.success, isFalse);

        // 2. Outbox operation must PRESERVE PENDING status (not marked FAILED)
        final op = await db.outboxOperationsDao.getOperationById(
          'op_auth_401_test',
        );
        expect(op, isNotNull);
        expect(op!.status, 'PENDING');
        expect(op.lastErrorCode, 'UNAUTHENTICATED');
        expect(op.retryCount, 0); // No retry penalty for auth expiry
      },
    );

    test(
      '9. Re-login after 401 session expiry allows SyncEngine to resume and sync pending outbox',
      () async {
        // Step 1: Seed pending outbox
        await db.outboxOperationsDao.insertOperation(
          OutboxOperationsTableCompanion(
            id: const Value('op_relogin_resume'),
            operationType: const Value('CREATE_MOVEMENT'),
            entityType: const Value('movement'),
            entityId: const Value('mov_resume_1'),
            endpointPath: const Value(
              '/api/v1/sessions/s1/checkpoints/c1/movements',
            ),
            httpMethod: const Value('POST'),
            payloadJson: const Value('{"movement_name":"TB Trans 01"}'),
            idempotencyKey: const Value('idem_relogin_key'),
            status: const Value('PENDING'),
            createdAt: Value(DateTime.now().toUtc().toIso8601String()),
            updatedAt: Value(DateTime.now().toUtc().toIso8601String()),
          ),
        );

        // Step 2: Seed session, checkpoint, and movement in Drift
        await db
            .into(db.shippingSessionsTable)
            .insert(
              const ShippingSessionsTableCompanion(
                id: Value('s1'),
                assignmentNo: Value('TRK-001'),
                cargoName: Value('Batubara'),
                totalQuantity: Value(50000.0),
                unit: Value('MT'),
                status: Value('in_progress'),
                customerName: Value('PT PLN'),
              ),
            );
        await db
            .into(db.sessionCheckpointsTable)
            .insert(
              const SessionCheckpointsTableCompanion(
                id: Value('c1'),
                shippingSessionId: Value('s1'),
                sequence: Value(1),
                name: Value('Kapal'),
                status: Value('in_progress'),
                templateSnapshot: Value('{}'),
              ),
            );
        await db
            .into(db.movementsTable)
            .insert(
              const MovementsTableCompanion(
                id: Value('mov_resume_1'),
                originCheckpointId: Value('c1'),
                movementName: Value('TB Trans 01'),
                movementType: Value('TONGKANG'),
                sequence: Value(1),
                status: Value('in_progress'),
                isPendingSync: Value(true),
              ),
            );

        // Step 3: Outbox processor with invalid token fails with 401
        apiClient.setAuthToken('stale_token');
        httpHandler = (options) async {
          if (options.headers['Authorization'] !=
              'Bearer new_fresh_token_456') {
            return ResponseBody.fromString(
              jsonEncode({'message': 'Unauthenticated.'}),
              401,
              headers: {
                'content-type': ['application/json'],
              },
            );
          }
          // On valid new token: success
          return ResponseBody.fromString(
            jsonEncode({
              'success': true,
              'message': 'Movement created.',
              'data': {'id': 'mov_resume_1', 'movement_name': 'TB Trans 01'},
            }),
            201,
            headers: {
              'content-type': ['application/json'],
            },
          );
        };

        final processor = OutboxProcessor(db: db, apiClient: apiClient);
        final initialResult = await processor.processOutbox();
        expect(initialResult.isAuthRequired, isTrue);

        // Step 4: Re-login simulates user logging in again
        httpHandler = (options) async {
          if (options.path == '/auth/login') {
            return ResponseBody.fromString(
              jsonEncode({
                'success': true,
                'data': {
                  'token': 'new_fresh_token_456',
                  'token_type': 'Bearer',
                  'user': {
                    'id': 'u1',
                    'name': 'Budi Santoso',
                    'email': 'fieldworker@lms.local',
                    'status': 'active',
                    'roles': ['field-worker'],
                  },
                },
              }),
              200,
              headers: {
                'content-type': ['application/json'],
              },
            );
          }
          // Now movement call succeeds with new token
          expect(
            options.headers['Authorization'],
            'Bearer new_fresh_token_456',
          );
          return ResponseBody.fromString(
            jsonEncode({
              'success': true,
              'message': 'Movement created.',
              'data': {'id': 'mov_resume_1', 'movement_name': 'TB Trans 01'},
            }),
            201,
            headers: {
              'content-type': ['application/json'],
            },
          );
        };

        await authRepo.login('fieldworker@lms.local', 'Admin@1234');
        expect(apiClient.authToken, 'new_fresh_token_456');

        // Step 5: Resume processing outbox with the renewed token
        final resumedResult = await processor.processOutbox();
        expect(resumedResult.success, isTrue);
        expect(resumedResult.processedCount, 1);
        expect(resumedResult.successCount, 1);

        // Step 6: Verify outbox operation is now SUCCESS
        final op = await db.outboxOperationsDao.getOperationById(
          'op_relogin_resume',
        );
        expect(op?.status, 'SUCCESS');
      },
    );

    test(
      '10. Logout revokes token on backend, clears local credentials, but PRESERVES Drift SQLite data',
      () async {
        await secureStorage.writeToken('active_token_to_logout');
        await secureStorage.writeUser(
          const AuthUser(
            id: 'u_logout',
            name: 'Worker',
            email: 'w@lms.local',
            roles: ['field-worker'],
            status: 'active',
          ),
        );
        apiClient.setAuthToken('active_token_to_logout');

        // Seed Drift outbox operation
        await db.outboxOperationsDao.insertOperation(
          OutboxOperationsTableCompanion(
            id: const Value('op_preserved_across_logout'),
            operationType: const Value('SAVE_REPORT_DRAFT'),
            entityType: const Value('report'),
            entityId: const Value('rep_1'),
            endpointPath: const Value(
              '/api/v1/sessions/s1/checkpoints/c1/movements/m1/report',
            ),
            httpMethod: const Value('POST'),
            payloadJson: const Value('{"notes":"Preserved"}'),
            idempotencyKey: const Value('idem_preserved'),
            status: const Value('PENDING'),
            createdAt: Value(DateTime.now().toUtc().toIso8601String()),
            updatedAt: Value(DateTime.now().toUtc().toIso8601String()),
          ),
        );

        var remoteLogoutCalled = false;
        httpHandler = (options) async {
          expect(options.path, '/auth/logout');
          expect(options.method, 'POST');
          expect(
            options.headers['Authorization'],
            'Bearer active_token_to_logout',
          );
          remoteLogoutCalled = true;

          return ResponseBody.fromString(
            jsonEncode({
              'success': true,
              'message': 'Logged out successfully.',
            }),
            200,
            headers: {
              'content-type': ['application/json'],
            },
          );
        };

        await authRepo.logout();

        // 1. Remote endpoint was contacted
        expect(remoteLogoutCalled, isTrue);

        // 2. Local token and user in secure storage are purged
        expect(await secureStorage.readToken(), isNull);
        expect(await secureStorage.readUser(), isNull);

        // 3. ApiClient token is cleared
        expect(apiClient.authToken, isNull);

        // 4. Invariant: Drift SQLite data is strictly preserved
        final op = await db.outboxOperationsDao.getOperationById(
          'op_preserved_across_logout',
        );
        expect(op, isNotNull);
        expect(op!.status, 'PENDING');
        expect(op.idempotencyKey, 'idem_preserved');
      },
    );
  });
}
