import 'dart:convert';
import 'dart:typed_data';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gtd_mobile_app/core/network/api_client.dart';
import 'package:gtd_mobile_app/core/network/api_exception.dart';
import 'package:gtd_mobile_app/features/auth/data/datasources/secure_token_storage.dart';
import 'package:gtd_mobile_app/features/auth/domain/entities/auth_user.dart';
import 'package:gtd_mobile_app/features/profile/data/repositories/offline_profile_repository.dart';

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
  late InMemorySecureTokenStorage storage;
  late OfflineProfileRepository profileRepo;
  late Future<ResponseBody> Function(RequestOptions options) httpHandler;

  setUp(() {
    dio = Dio(BaseOptions(baseUrl: ApiClient.defaultBaseUrl));
    dio.httpClientAdapter = MockHttpHandlerAdapter((options) async {
      return httpHandler(options);
    });
    apiClient = ApiClient(dio: dio, initialToken: 'valid_sanctum_token');
    storage = InMemorySecureTokenStorage();
    profileRepo = OfflineProfileRepository(
      apiClient: apiClient,
      storage: storage,
    );
  });

  group('OfflineProfileRepository Unit & Offline Tests', () {
    test(
      '1. Online fetch: GET /api/v1/auth/me populates Profile entity and caches AuthUser in SecureTokenStorage',
      () async {
        httpHandler = (options) async {
          expect(options.method, equals('GET'));
          expect(options.path, contains('/auth/me'));
          expect(
            options.headers['Authorization'],
            equals('Bearer valid_sanctum_token'),
          );

          return ResponseBody.fromString(
            jsonEncode({
              'success': true,
              'message': 'Request successful.',
              'data': {
                'id': '01m1hgv197vngd29682pab8xy5',
                'name': 'Budi Santoso',
                'email': 'fieldworker@lms.local',
                'status': 'active',
                'status_label': 'Active',
                'phone': '+62 812 3456 7890',
                'avatar_url': null,
                'roles': ['field-worker'],
                'permissions': [],
                'created_at': '2026-09-02T16:57:05.000000Z',
                'updated_at': '2026-09-03T18:55:54.000000Z',
              },
            }),
            200,
            headers: {
              'content-type': ['application/json'],
            },
          );
        };

        final profile = await profileRepo.getProfile();

        expect(profile.fullName, equals('Budi Santoso'));
        expect(profile.email, equals('fieldworker@lms.local'));
        expect(profile.phone, equals('+62 812 3456 7890'));
        expect(profile.role, equals('Field Worker'));
        expect(profile.status, equals('active'));

        // Verify cached in secure storage
        final cachedUser = await storage.readUser();
        expect(cachedUser, isNotNull);
        expect(cachedUser!.name, equals('Budi Santoso'));
        expect(cachedUser.email, equals('fieldworker@lms.local'));
      },
    );

    test(
      '2. Offline fallback: When network fails, serves cached Profile from SecureTokenStorage without error',
      () async {
        // Pre-seed storage with cached user
        await storage.writeUser(
          const AuthUser(
            id: 'cached_id_01',
            name: 'Ahmad Subari (Offline)',
            email: 'ahmad@lms.local',
            roles: ['field-worker'],
            status: 'active',
            phone: '+62 811 9988 7766',
          ),
        );

        // Network throws connection error
        httpHandler = (options) async {
          throw DioException(
            requestOptions: options,
            error: 'Connection refused',
            type: DioExceptionType.connectionError,
          );
        };

        final profile = await profileRepo.getProfile();

        expect(profile.fullName, equals('Ahmad Subari (Offline)'));
        expect(profile.email, equals('ahmad@lms.local'));
        expect(profile.phone, equals('+62 811 9988 7766'));
        expect(profile.role, equals('Field Worker'));
      },
    );

    test(
      '3. Auth expiration: HTTP 401 propagates ApiException to trigger re-auth state transition',
      () async {
        httpHandler = (options) async {
          return ResponseBody.fromString(
            jsonEncode({'message': 'Unauthenticated.'}),
            401,
            headers: {
              'content-type': ['application/json'],
            },
          );
        };

        expect(
          () => profileRepo.getProfile(),
          throwsA(
            isA<ApiException>().having((e) => e.statusCode, 'statusCode', 401),
          ),
        );
      },
    );

    test(
      '4. Logout: Calls server logout endpoint and clears secure storage',
      () async {
        bool serverLogoutCalled = false;
        httpHandler = (options) async {
          if (options.path.contains('/auth/logout')) {
            serverLogoutCalled = true;
            return ResponseBody.fromString(
              jsonEncode({'success': true, 'message': 'Logged out.'}),
              200,
              headers: {
                'content-type': ['application/json'],
              },
            );
          }
          throw ApiException(statusCode: 404, message: 'Not found');
        };

        await storage.writeToken('token_to_clear');
        await storage.writeUser(
          const AuthUser(
            id: 'user_to_clear',
            name: 'User',
            email: 'user@test.local',
            roles: ['staff'],
            status: 'active',
          ),
        );

        final result = await profileRepo.logout();

        expect(result, isTrue);
        expect(serverLogoutCalled, isTrue);
        expect(await storage.readToken(), isNull);
        expect(await storage.readUser(), isNull);
      },
    );
  });
}
