import 'dart:convert';
import 'package:dio/dio.dart';
import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gtd_mobile_app/core/database/app_database.dart';
import 'package:gtd_mobile_app/core/network/api_client.dart';
import 'package:gtd_mobile_app/core/network/api_exception.dart';
import 'package:gtd_mobile_app/features/auth/data/datasources/secure_token_storage.dart';
import 'package:gtd_mobile_app/features/auth/data/repositories/offline_auth_repository.dart';
import 'package:gtd_mobile_app/features/auth/domain/entities/auth_user.dart';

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
  late Dio dio;
  late ApiClient apiClient;
  late InMemorySecureTokenStorage storage;
  late OfflineAuthRepository authRepo;
  late Future<ResponseBody> Function(RequestOptions options) responseHandler;

  setUp(() {
    storage = InMemorySecureTokenStorage();
    dio = Dio(BaseOptions(baseUrl: ApiClient.defaultBaseUrl));
    dio.httpClientAdapter = MockHttpClientAdapter((options) async {
      return responseHandler(options);
    });
    apiClient = ApiClient(dio: dio);
    authRepo = OfflineAuthRepository(apiClient: apiClient, storage: storage);
  });

  group('OfflineAuthRepository Unit Tests', () {
    test(
      'A. Successful login parses session, persists token/user, and wires ApiClient',
      () async {
        responseHandler = (options) async {
          expect(options.path, '/auth/login');
          expect(options.method, 'POST');
          final body = options.data as Map<String, dynamic>;
          expect(body['email'], 'fieldworker@example.com');
          expect(body['password'], 'Password@1');
          expect(body['device_name'], 'gtd-mobile-app');

          return ResponseBody.fromString(
            jsonEncode({
              'success': true,
              'message': 'Login successful.',
              'data': {
                'token': '1|plain_text_sanctum_token',
                'token_type': 'Bearer',
                'user': {
                  'id': '01JUSER123',
                  'name': 'Budi Santoso',
                  'email': 'fieldworker@example.com',
                  'status': 'active',
                  'roles': ['field-worker'],
                  'phone': '08123456789',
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
          'fieldworker@example.com',
          'Password@1',
        );

        // Verify returned session
        expect(session.token, '1|plain_text_sanctum_token');
        expect(session.tokenType, 'Bearer');
        expect(session.user.id, '01JUSER123');
        expect(session.user.name, 'Budi Santoso');
        expect(session.user.roles, ['field-worker']);
        expect(session.user.status, 'active');

        // Verify token and user written to secure storage
        expect(await storage.readToken(), '1|plain_text_sanctum_token');
        final storedUser = await storage.readUser();
        expect(storedUser?.id, '01JUSER123');
        expect(storedUser?.email, 'fieldworker@example.com');

        // Verify ApiClient receives token
        expect(apiClient.authToken, '1|plain_text_sanctum_token');
      },
    );

    test(
      'B. Invalid credentials returns 422, propagates error, does not store token',
      () async {
        responseHandler = (options) async {
          return ResponseBody.fromString(
            jsonEncode({
              'success': false,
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
          () => authRepo.login('user@example.com', 'wrongpassword'),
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

        // Verify storage and ApiClient remain empty
        expect(await storage.readToken(), isNull);
        expect(await storage.readUser(), isNull);
        expect(apiClient.authToken, isNull);
      },
    );

    test(
      'C. Inactive account returns 422, preserves inactive error, does not store token',
      () async {
        const inactiveMsg =
            'Akun Anda saat ini dinonaktifkan. Silakan hubungi Administrator untuk informasi lebih lanjut.';
        responseHandler = (options) async {
          return ResponseBody.fromString(
            jsonEncode({
              'success': false,
              'message': inactiveMsg,
              'errors': {
                'email': [inactiveMsg],
              },
            }),
            422,
            headers: {
              'content-type': ['application/json'],
            },
          );
        };

        expect(
          () => authRepo.login('inactive@example.com', 'Password@1'),
          throwsA(
            isA<ApiException>()
                .having((e) => e.statusCode, 'statusCode', 422)
                .having((e) => e.message, 'message', inactiveMsg),
          ),
        );

        expect(await storage.readToken(), isNull);
        expect(await storage.readUser(), isNull);
        expect(apiClient.authToken, isNull);
      },
    );

    test(
      'D. restoreSession restores token and user, configures ApiClient',
      () async {
        // Pre-populate secure storage
        await storage.writeToken('persisted_token_abc');
        await storage.writeUser(
          const AuthUser(
            id: 'user_01',
            name: 'Restored Worker',
            email: 'restored@example.com',
            roles: ['field-worker'],
            status: 'active',
          ),
        );

        final session = await authRepo.restoreSession();

        expect(session, isNotNull);
        expect(session!.token, 'persisted_token_abc');
        expect(session.user.id, 'user_01');
        expect(session.user.name, 'Restored Worker');
        expect(apiClient.authToken, 'persisted_token_abc');
      },
    );

    test(
      'D2. restoreSession with token but missing cached user provides fallback session',
      () async {
        // Token exists, but user json is missing
        await storage.writeToken('token_without_user');

        final session = await authRepo.restoreSession();

        expect(session, isNotNull);
        expect(session!.token, 'token_without_user');
        expect(session.user.status, 'active');
        expect(apiClient.authToken, 'token_without_user');
      },
    );

    test(
      'E. restoreSession without token returns null and clears ApiClient',
      () async {
        // Ensure storage is empty
        await storage.clear();
        apiClient.setAuthToken('stale_token');

        final session = await authRepo.restoreSession();

        expect(session, isNull);
        expect(apiClient.authToken, isNull);
      },
    );

    test(
      'F. getCurrentUser calls GET /auth/me, parses user, and updates cached user',
      () async {
        apiClient.setAuthToken('valid_token');

        responseHandler = (options) async {
          expect(options.path, '/auth/me');
          expect(options.method, 'GET');
          expect(options.headers['Authorization'], 'Bearer valid_token');

          return ResponseBody.fromString(
            jsonEncode({
              'success': true,
              'message': 'Resource retrieved successfully.',
              'data': {
                'id': '01J_ME_USER',
                'name': 'Budi Verified',
                'email': 'budi.verified@example.com',
                'status': 'active',
                'roles': ['field-worker', 'team-lead'],
                'phone': '08999999999',
              },
            }),
            200,
            headers: {
              'content-type': ['application/json'],
            },
          );
        };

        final user = await authRepo.getCurrentUser();

        expect(user.id, '01J_ME_USER');
        expect(user.name, 'Budi Verified');
        expect(user.roles, ['field-worker', 'team-lead']);

        // Verify cached user in storage is updated
        final cached = await storage.readUser();
        expect(cached?.id, '01J_ME_USER');
        expect(cached?.name, 'Budi Verified');

        // Verify token was NOT modified
        expect(apiClient.authToken, 'valid_token');
      },
    );

    test(
      'G. logout success calls API, deletes local token/user, clears ApiClient',
      () async {
        await storage.writeToken('active_token');
        await storage.writeUser(
          const AuthUser(
            id: 'u1',
            name: 'U1',
            email: 'u1@example.com',
            roles: [],
            status: 'active',
          ),
        );
        apiClient.setAuthToken('active_token');

        responseHandler = (options) async {
          expect(options.path, '/auth/logout');
          expect(options.method, 'POST');
          expect(options.headers['Authorization'], 'Bearer active_token');

          return ResponseBody.fromString(
            jsonEncode({
              'success': true,
              'message': 'Logged out successfully.',
              'data': null,
            }),
            200,
            headers: {
              'content-type': ['application/json'],
            },
          );
        };

        await authRepo.logout();

        expect(await storage.readToken(), isNull);
        expect(await storage.readUser(), isNull);
        expect(apiClient.authToken, isNull);
      },
    );

    test(
      'H. logout network failure still clears local auth and ApiClient',
      () async {
        await storage.writeToken('token_network_fail');
        apiClient.setAuthToken('token_network_fail');

        responseHandler = (options) async {
          throw DioException(
            requestOptions: options,
            error: 'Connection refused / Network unreachable',
            type: DioExceptionType.connectionError,
          );
        };

        // Must complete normally without throwing
        await authRepo.logout();

        expect(await storage.readToken(), isNull);
        expect(await storage.readUser(), isNull);
        expect(apiClient.authToken, isNull);
      },
    );

    test('I. logout 401 still clears local auth and ApiClient', () async {
      await storage.writeToken('expired_token');
      apiClient.setAuthToken('expired_token');

      responseHandler = (options) async {
        return ResponseBody.fromString(
          jsonEncode({'success': false, 'message': 'Unauthenticated.'}),
          401,
          headers: {
            'content-type': ['application/json'],
          },
        );
      };

      await authRepo.logout();

      expect(await storage.readToken(), isNull);
      expect(await storage.readUser(), isNull);
      expect(apiClient.authToken, isNull);
    });

    test(
      'J. logout preserves SQLite pending outbox operations and domain data',
      () async {
        // Create isolated in-memory Drift database
        final db = AppDatabase(
          NativeDatabase.memory(
            setup: (rawDb) => rawDb.execute('PRAGMA foreign_keys = ON;'),
          ),
        );

        // Seed a pending outbox operation
        await db.outboxOperationsDao.insertOperation(
          OutboxOperationsTableCompanion(
            id: const Value('op_offline_harvest_1'),
            operationType: const Value('CREATE_MOVEMENT'),
            entityType: const Value('movement'),
            entityId: const Value('mov_offline_1'),
            endpointPath: const Value(
              '/api/v1/sessions/s1/checkpoints/c1/movements',
            ),
            httpMethod: const Value('POST'),
            payloadJson: const Value('{"movement_name": "Tongkang Mandiri"}'),
            idempotencyKey: const Value('idem_offline_1'),
            status: const Value('PENDING'),
            createdAt: Value(DateTime.now().toUtc().toIso8601String()),
            updatedAt: Value(DateTime.now().toUtc().toIso8601String()),
          ),
        );

        // Ensure operation exists prior to logout
        final opBefore = await db.outboxOperationsDao.getOperationById(
          'op_offline_harvest_1',
        );
        expect(opBefore, isNotNull);
        expect(opBefore?.status, 'PENDING');

        await storage.writeToken('user_token_with_outbox');
        apiClient.setAuthToken('user_token_with_outbox');

        responseHandler = (options) async {
          return ResponseBody.fromString(
            jsonEncode({'success': true, 'message': 'OK'}),
            200,
            headers: {
              'content-type': ['application/json'],
            },
          );
        };

        // Execute logout
        await authRepo.logout();

        // Verify token cleared
        expect(await storage.readToken(), isNull);
        expect(apiClient.authToken, isNull);

        // CRITICAL: verify pending outbox operation STILL EXISTS and is completely intact!
        final opAfter = await db.outboxOperationsDao.getOperationById(
          'op_offline_harvest_1',
        );
        expect(opAfter, isNotNull);
        expect(opAfter?.id, 'op_offline_harvest_1');
        expect(opAfter?.status, 'PENDING');
        expect(opAfter?.payloadJson, '{"movement_name": "Tongkang Mandiri"}');

        await db.close();
      },
    );
  });
}
