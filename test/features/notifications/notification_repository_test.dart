import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gtd_mobile_app/core/network/api_client.dart';
import 'package:gtd_mobile_app/features/auth/data/datasources/secure_token_storage.dart';
import 'package:gtd_mobile_app/features/auth/data/repositories/offline_auth_repository.dart';
import 'package:gtd_mobile_app/features/auth/domain/entities/auth_user.dart';
import 'package:gtd_mobile_app/features/notifications/data/repositories/online_notification_repository.dart';

class _CapturedRequest {
  _CapturedRequest({
    required this.method,
    required this.path,
    required this.queryParameters,
    required this.data,
  });

  final String method;
  final String path;
  final Map<String, dynamic> queryParameters;
  final dynamic data;
}

class _FakeHttpClientAdapter implements HttpClientAdapter {
  _FakeHttpClientAdapter(this._handler);

  final ResponseBody Function(RequestOptions options) _handler;
  final List<_CapturedRequest> requests = [];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requests.add(
      _CapturedRequest(
        method: options.method,
        path: options.path,
        queryParameters: Map<String, dynamic>.from(options.queryParameters),
        data: options.data,
      ),
    );
    return _handler(options);
  }

  @override
  void close({bool force = false}) {}
}

class _InMemoryTokenStorage implements SecureTokenStorage {
  String? token = 'initial_sanctum_token';
  AuthUser? user = const AuthUser(
    id: '10',
    name: 'Worker',
    email: 'worker@gtd.co.id',
    roles: ['field-worker'],
    status: 'active',
  );

  @override
  Future<void> writeToken(String t) async => token = t;

  @override
  Future<String?> readToken() async => token;

  @override
  Future<void> deleteToken() async => token = null;

  @override
  Future<void> writeUser(AuthUser u) async => user = u;

  @override
  Future<AuthUser?> readUser() async => user;

  @override
  Future<void> deleteUser() async => user = null;

  @override
  Future<void> clear() async {
    token = null;
    user = null;
  }
}

ResponseBody _jsonResponse(Map<String, dynamic> body, {int statusCode = 200}) {
  return ResponseBody.fromString(
    jsonEncode(body),
    statusCode,
    headers: {
      Headers.contentTypeHeader: ['application/json'],
    },
  );
}

void main() {
  group('OnlineNotificationRepository', () {
    test('getNotifications parses cursor page, items, and unread_only query', () async {
      final adapter = _FakeHttpClientAdapter((options) {
        return _jsonResponse({
          'success': true,
          'message': 'OK',
          'data': {
            'unread_count': 3,
            'next_cursor': 'cur_page_2',
            'has_more': true,
            'items': [
              {
                'id': 'notif-1',
                'event_code': 'SESSION_ASSIGNED',
                'type': 'assignment',
                'title': 'Anda ditugaskan di Step 2',
                'assignment_no': 'TRK-2026-001',
                'shipping_session_id': '42',
                'session_checkpoint_id': '88',
                'checkpoint_sequence': 2,
                'read_at': null,
                'created_at': '2026-12-28T10:00:00Z',
                'created_at_human': '2 menit lalu',
              },
            ],
          },
        });
      });

      final dio = Dio(BaseOptions(baseUrl: 'http://localhost:8000/api/v1'))
        ..httpClientAdapter = adapter;
      final repo = OnlineNotificationRepository(ApiClient(dio: dio));

      final page = await repo.getNotifications(
        cursor: 'cur_page_1',
        limit: 10,
        unreadOnly: true,
      );

      expect(adapter.requests, hasLength(1));
      expect(adapter.requests.first.method, 'GET');
      expect(adapter.requests.first.path, '/notifications');
      expect(adapter.requests.first.queryParameters, {
        'limit': 10,
        'unread_only': 1,
        'cursor': 'cur_page_1',
      });

      expect(page.unreadCount, 3);
      expect(page.nextCursor, 'cur_page_2');
      expect(page.hasMore, isTrue);
      expect(page.items, hasLength(1));
      expect(page.items.first.id, 'notif-1');
      expect(page.items.first.shippingSessionId, '42');
      expect(page.items.first.sessionCheckpointId, '88');
      expect(page.items.first.checkpointSequence, 2);
      expect(page.items.first.isUnread, isTrue);
    });

    test('getUnreadCount, markAsRead, markAllAsRead, and registerDevice hit expected endpoints', () async {
      final adapter = _FakeHttpClientAdapter((options) {
        if (options.path == '/notifications/unread-count') {
          return _jsonResponse({
            'success': true,
            'message': 'OK',
            'data': {'unread_count': 7},
          });
        }
        if (options.path == '/notifications/notif-1/read') {
          return _jsonResponse({
            'success': true,
            'message': 'OK',
            'data': {'unread_count': 6},
          });
        }
        if (options.path == '/notifications/read-all') {
          return _jsonResponse({
            'success': true,
            'message': 'OK',
            'data': {'unread_count': 0},
          });
        }
        if (options.path == '/devices') {
          return _jsonResponse({
            'success': true,
            'message': 'Registered',
            'data': {'id': 1},
          });
        }
        return _jsonResponse({'success': false, 'message': 'Not found'}, statusCode: 404);
      });

      final dio = Dio(BaseOptions(baseUrl: 'http://localhost:8000/api/v1'))
        ..httpClientAdapter = adapter;
      final repo = OnlineNotificationRepository(ApiClient(dio: dio));

      expect(await repo.getUnreadCount(), 7);
      expect(await repo.markAsRead('notif-1'), 6);
      expect(await repo.markAllAsRead(), 0);

      await repo.registerDevice(
        pushId: 'fcm-token-abc',
        pushIdType: 'fcm_token',
        platform: 'android',
        deviceName: 'Pixel-Test',
      );

      final deviceReq = adapter.requests.last;
      expect(deviceReq.method, 'POST');
      expect(deviceReq.path, '/devices');
      expect(deviceReq.data, {
        'push_id': 'fcm-token-abc',
        'push_id_type': 'fcm_token',
        'platform': 'android',
        'device_name': 'Pixel-Test',
      });
    });
  });

  group('OfflineAuthRepository logout with push_id', () {
    test('sends push_id in POST /auth/logout and clears local storage', () async {
      final adapter = _FakeHttpClientAdapter((options) {
        return _jsonResponse({'success': true, 'message': 'Logged out'});
      });
      final dio = Dio(BaseOptions(baseUrl: 'http://localhost:8000/api/v1'))
        ..httpClientAdapter = adapter;
      final storage = _InMemoryTokenStorage();
      final repo = OfflineAuthRepository(
        apiClient: ApiClient(dio: dio, initialToken: 'tok'),
        storage: storage,
        resolvePushIdForLogout: () => 'fcm-device-token-1',
      );

      await repo.logout();

      expect(adapter.requests, hasLength(1));
      expect(adapter.requests.first.method, 'POST');
      expect(adapter.requests.first.path, '/auth/logout');
      expect(adapter.requests.first.data, {'push_id': 'fcm-device-token-1'});
      expect(storage.token, isNull);
      expect(storage.user, isNull);
    });

    test('best-effort logout never blocks local cleanup when offline', () async {
      final adapter = _FakeHttpClientAdapter((options) {
        throw DioException(
          requestOptions: options,
          type: DioExceptionType.connectionError,
          message: 'No internet',
        );
      });
      final dio = Dio(BaseOptions(baseUrl: 'http://localhost:8000/api/v1'))
        ..httpClientAdapter = adapter;
      final storage = _InMemoryTokenStorage();
      final repo = OfflineAuthRepository(
        apiClient: ApiClient(dio: dio, initialToken: 'tok'),
        storage: storage,
        resolvePushIdForLogout: () => 'fcm-device-token-offline',
      );

      await repo.logout();

      expect(storage.token, isNull);
      expect(storage.user, isNull);
    });
  });
}
