import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:gtd_mobile_app/core/router/app_router.dart';
import 'package:gtd_mobile_app/core/services/push_messaging_gateway.dart';
import 'package:gtd_mobile_app/core/services/push_notification_service.dart';
import 'package:gtd_mobile_app/features/auth/domain/entities/auth_session.dart';
import 'package:gtd_mobile_app/features/auth/domain/entities/auth_state.dart';
import 'package:gtd_mobile_app/features/auth/domain/entities/auth_user.dart';
import 'package:gtd_mobile_app/features/notifications/domain/entities/app_notification.dart';
import 'package:gtd_mobile_app/features/notifications/domain/notification_deep_link.dart';
import 'package:gtd_mobile_app/features/notifications/domain/repositories/notification_repository.dart';
import 'package:gtd_mobile_app/features/notifications/presentation/providers/notification_providers.dart';

class _FakePushMessagingGateway implements PushMessagingGateway {
  bool permissionRequested = false;
  String? tokenToReturn = 'fake-fcm-token-1';
  PushPayload? initialMessage;

  final StreamController<String> tokenRefreshController =
      StreamController<String>.broadcast();
  final StreamController<PushPayload> foregroundController =
      StreamController<PushPayload>.broadcast();
  final StreamController<PushPayload> openedAppController =
      StreamController<PushPayload>.broadcast();

  @override
  Future<bool> requestPermission() async {
    permissionRequested = true;
    return true;
  }

  @override
  Future<String?> getToken() async => tokenToReturn;

  @override
  Stream<String> get onTokenRefresh => tokenRefreshController.stream;

  @override
  Stream<PushPayload> get onForegroundMessage => foregroundController.stream;

  @override
  Stream<PushPayload> get onMessageOpenedApp => openedAppController.stream;

  @override
  Future<PushPayload?> getInitialMessage() async => initialMessage;

  Future<void> dispose() async {
    await tokenRefreshController.close();
    await foregroundController.close();
    await openedAppController.close();
  }
}

class _ShownLocalNotification {
  _ShownLocalNotification({
    required this.id,
    required this.title,
    required this.body,
    required this.channelId,
    required this.payload,
    this.tag,
  });

  final int id;
  final String title;
  final String body;
  final String channelId;
  final PushPayload payload;
  final String? tag;
}

class _FakeLocalNotificationGateway implements LocalNotificationGateway {
  String? initializedChannelId;
  void Function(PushPayload payload)? onSelectCallback;
  final List<_ShownLocalNotification> shown = [];

  @override
  Future<void> initialize({
    required String channelId,
    required String channelName,
    required String channelDescription,
    required void Function(PushPayload payload) onSelectPayload,
  }) async {
    initializedChannelId = channelId;
    onSelectCallback = onSelectPayload;
  }

  @override
  Future<void> show({
    required int id,
    required String title,
    required String body,
    required String channelId,
    required String channelName,
    required String channelDescription,
    required PushPayload payload,
    String? tag,
  }) async {
    shown.add(
      _ShownLocalNotification(
        id: id,
        title: title,
        body: body,
        channelId: channelId,
        payload: payload,
        tag: tag,
      ),
    );
  }
}

class _RegisteredDeviceCall {
  _RegisteredDeviceCall({
    required this.pushId,
    required this.pushIdType,
    required this.platform,
    this.deviceName,
  });

  final String pushId;
  final String pushIdType;
  final String platform;
  final String? deviceName;
}

class _FakeNotificationRepository implements NotificationRepository {
  int unreadCountToReturn = 4;
  int unreadCountCalls = 0;
  final List<_RegisteredDeviceCall> registeredDevices = [];

  @override
  Future<NotificationPage> getNotifications({
    String? cursor,
    int limit = 20,
    bool unreadOnly = false,
  }) async {
    return const NotificationPage(unreadCount: 0, items: [], hasMore: false);
  }

  @override
  Future<int> getUnreadCount() async {
    unreadCountCalls++;
    return unreadCountToReturn;
  }

  @override
  Future<int> markAsRead(String notificationId) async => 0;

  @override
  Future<int> markAllAsRead() async => 0;

  @override
  Future<void> registerDevice({
    required String pushId,
    String pushIdType = 'fcm_token',
    required String platform,
    String? deviceName,
  }) async {
    registeredDevices.add(
      _RegisteredDeviceCall(
        pushId: pushId,
        pushIdType: pushIdType,
        platform: platform,
        deviceName: deviceName,
      ),
    );
  }

  @override
  Future<void> revokeDevice({required String pushId}) async {}
}

GoRouterState _makeRouterState(String uriString) {
  final uri = Uri.parse(uriString);
  return GoRouterState(
    const _NullRouteConfiguration(),
    uri: uri,
    matchedLocation: uri.path,
    fullPath: uri.path,
    pathParameters: const {},
    pageKey: const ValueKey<String>('test-key'),
  );
}

final class _NullRouteConfiguration implements RouteConfiguration {
  const _NullRouteConfiguration();

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

void main() {
  group('PushPayload parsing', () {
    test('normalizes empty strings to null and parses valid sequence', () {
      final emptyPayload = PushPayload.fromDataMap({
        'notification_id': '  ',
        'event_code': 'SESSION_ASSIGNED',
        'shipping_session_id': '',
        'session_checkpoint_id': '',
        'checkpoint_sequence': '',
      });

      expect(emptyPayload.notificationId, isNull);
      expect(emptyPayload.shippingSessionId, isNull);
      expect(emptyPayload.sessionCheckpointId, isNull);
      expect(emptyPayload.checkpointSequence, isNull);

      final populated = PushPayload.fromDataMap(
        {
          'notification_id': 'n-123',
          'event_code': 'SESSION_ASSIGNED',
          'shipping_session_id': '42',
          'session_checkpoint_id': '99',
          'checkpoint_sequence': '2',
        },
        title: 'Tugas Baru',
        body: 'Anda ditugaskan di Step 2',
      );

      expect(populated.notificationId, 'n-123');
      expect(populated.shippingSessionId, '42');
      expect(populated.sessionCheckpointId, '99');
      expect(populated.checkpointSequence, 2);
      expect(populated.title, 'Tugas Baru');
      expect(populated.body, 'Anda ditugaskan di Step 2');
    });
  });

  group('NotificationDeepLinkResolver', () {
    test('routes operational role with checkpoint_sequence to /assignments/:id?step=:seq', () {
      const payload = PushPayload(
        shippingSessionId: '42',
        sessionCheckpointId: '88',
        checkpointSequence: 2,
      );

      final route = NotificationDeepLinkResolver.resolveRoute(
        payload: payload,
        userRoles: const ['field-worker'],
        isAuthenticated: true,
      );

      expect(route, '/assignments/42?step=2');
    });

    test('omits ?step= when checkpoint_sequence is null/empty (multi-stage batch assign)', () {
      final payload = PushPayload.fromDataMap({
        'shipping_session_id': '42',
        'session_checkpoint_id': '',
        'checkpoint_sequence': '',
      });

      final route = NotificationDeepLinkResolver.resolveRoute(
        payload: payload,
        userRoles: const ['supervisor'],
        isAuthenticated: true,
      );

      expect(route, '/assignments/42');
    });

    test('routes customer role and unknown roles to /notifications inbox', () {
      const payload = PushPayload(
        shippingSessionId: '42',
        checkpointSequence: 1,
      );

      expect(
        NotificationDeepLinkResolver.resolveRoute(
          payload: payload,
          userRoles: const ['customer'],
          isAuthenticated: true,
        ),
        '/notifications',
      );

      expect(
        NotificationDeepLinkResolver.resolveRoute(
          payload: payload,
          userRoles: const ['guest'],
          isAuthenticated: true,
        ),
        '/notifications',
      );
    });

    test('redirects unauthenticated tap to /login?redirect=... and post-login honors role', () {
      const payload = PushPayload(
        shippingSessionId: '42',
        checkpointSequence: 3,
      );

      final loginRoute = NotificationDeepLinkResolver.resolveRoute(
        payload: payload,
        userRoles: const [],
        isAuthenticated: false,
      );

      expect(loginRoute, '/login?redirect=%2Fassignments%2F42%3Fstep%3D3');

      final workerState = GlobalAuthState.authenticated(
        const AuthSession(
          token: 't1',
          tokenType: 'Bearer',
          user: AuthUser(
            id: '1',
            name: 'Worker',
            email: 'w@gtd.co.id',
            roles: ['field-worker'],
            status: 'active',
          ),
        ),
      );
      expect(
        appRouterRedirect(workerState, _makeRouterState(loginRoute)),
        '/assignments/42?step=3',
      );

      final customerState = GlobalAuthState.authenticated(
        const AuthSession(
          token: 't2',
          tokenType: 'Bearer',
          user: AuthUser(
            id: '2',
            name: 'Cust',
            email: 'c@gtd.co.id',
            roles: ['customer'],
            status: 'active',
          ),
        ),
      );
      expect(
        appRouterRedirect(customerState, _makeRouterState(loginRoute)),
        '/notifications',
      );
    });

    test(
      'routes SESSION_UNASSIGNED to /notifications even when shipping_session_id and step are populated',
      () {
        const payload = PushPayload(
          notificationId: 'notif-unassigned-1',
          eventCode: 'SESSION_UNASSIGNED',
          shippingSessionId: '42',
          sessionCheckpointId: '88',
          checkpointSequence: 2,
          assignmentNo: 'LTR-2C-001',
        );

        expect(
          NotificationDeepLinkResolver.resolveRoute(
            payload: payload,
            userRoles: const ['field-worker'],
            isAuthenticated: true,
          ),
          '/notifications',
        );

        expect(
          NotificationDeepLinkResolver.resolveRoute(
            payload: PushPayload.fromDataMap({
              'event_code': ' session_unassigned ',
              'shipping_session_id': '42',
              'checkpoint_sequence': '2',
            }),
            userRoles: const ['supervisor'],
            isAuthenticated: true,
          ),
          '/notifications',
        );

        // Unauthenticated tap preserves /notifications redirect, not /assignments/...
        expect(
          NotificationDeepLinkResolver.resolveRoute(
            payload: payload,
            userRoles: const [],
            isAuthenticated: false,
          ),
          '/login?redirect=%2Fnotifications',
        );

        // AppNotification classifies SESSION_UNASSIGNED as unassigned (not assigned)
        final notif = AppNotification.fromJson({
          'id': 'n-u1',
          'event_code': 'SESSION_UNASSIGNED',
          'type': 'session_unassigned',
          'title': 'Penugasan Anda pada sesi #LTR-2C-001 telah dicabut.',
          'shipping_session_id': '42',
          'url': null,
        });
        expect(notif.category, NotificationCategory.unassigned);
        expect(notif.shortHeading, 'Penugasan Dicabut');
        expect(notif.url, isNull);
      },
    );
  });

  group('PushNotificationService with fake gateways', () {
    late _FakePushMessagingGateway messagingGateway;
    late _FakeLocalNotificationGateway localGateway;
    late _FakeNotificationRepository repository;
    late PushNotificationService service;

    setUp(() {
      messagingGateway = _FakePushMessagingGateway();
      localGateway = _FakeLocalNotificationGateway();
      repository = _FakeNotificationRepository();
      service = PushNotificationService(
        messagingGateway: messagingGateway,
        localNotificationGateway: localGateway,
        notificationRepository: repository,
        platformOverride: 'android',
        deviceNameOverride: 'Android-Emulator',
      );
    });

    tearDown(() async {
      await service.dispose();
      await messagingGateway.dispose();
    });

    test('requests permission and registers device after login, re-registers onTokenRefresh', () async {
      await service.initialize(
        onForegroundReceived: (_) {},
        onNotificationTapped: (_) {},
      );

      expect(localGateway.initializedChannelId, 'gtd_shipping_updates');
      expect(messagingGateway.permissionRequested, isFalse);
      expect(repository.registeredDevices, isEmpty);

      await service.onAuthenticated();

      expect(messagingGateway.permissionRequested, isTrue);
      expect(repository.registeredDevices, hasLength(1));
      expect(repository.registeredDevices.first.pushId, 'fake-fcm-token-1');
      expect(repository.registeredDevices.first.pushIdType, 'fcm_token');
      expect(repository.registeredDevices.first.platform, 'android');
      expect(repository.registeredDevices.first.deviceName, 'Android-Emulator');

      // Token refresh while authenticated re-registers
      messagingGateway.tokenRefreshController.add('fake-fcm-token-2');
      await Future<void>.delayed(Duration.zero);

      expect(repository.registeredDevices, hasLength(2));
      expect(repository.registeredDevices.last.pushId, 'fake-fcm-token-2');

      // Logout returns latest push_id and stops auto-registration on future refresh
      final logoutPushId = service.consumePushIdForLogout();
      expect(logoutPushId, 'fake-fcm-token-2');

      messagingGateway.tokenRefreshController.add('fake-fcm-token-3');
      await Future<void>.delayed(Duration.zero);
      expect(repository.registeredDevices, hasLength(2));
    });

    test('shows local notification on gtd_shipping_updates channel in foreground and forwards taps', () async {
      final foregroundReceived = <PushPayload>[];
      final tapped = <PushPayload>[];

      await service.initialize(
        onForegroundReceived: foregroundReceived.add,
        onNotificationTapped: tapped.add,
      );

      const fgPayload = PushPayload(
        notificationId: 'notif-fg-1',
        eventCode: 'SESSION_UPDATED',
        shippingSessionId: '55',
        checkpointSequence: 2,
        title: 'Progres Pengiriman',
        body: 'Tahap 1 selesai',
      );

      messagingGateway.foregroundController.add(fgPayload);
      await Future<void>.delayed(Duration.zero);

      expect(localGateway.shown, hasLength(1));
      expect(localGateway.shown.first.channelId, 'gtd_shipping_updates');
      expect(localGateway.shown.first.tag, 'session_updated:55');
      expect(localGateway.shown.first.title, 'Progres Pengiriman');
      expect(foregroundReceived, hasLength(1));

      // Second foreground message for same event + session uses identical id & tag (replaces banner)
      const fgPayload2 = PushPayload(
        notificationId: 'notif-fg-2',
        eventCode: 'SESSION_UPDATED',
        shippingSessionId: '55',
        checkpointSequence: 3,
        title: 'Progres Pengiriman',
        body: 'Tahap 2 selesai',
      );
      messagingGateway.foregroundController.add(fgPayload2);
      await Future<void>.delayed(Duration.zero);

      expect(localGateway.shown, hasLength(2));
      expect(localGateway.shown[1].tag, 'session_updated:55');
      expect(localGateway.shown[1].id, localGateway.shown[0].id);

      // Background tap
      const bgPayload = PushPayload(
        notificationId: 'notif-bg-1',
        shippingSessionId: '77',
      );
      messagingGateway.openedAppController.add(bgPayload);
      await Future<void>.delayed(Duration.zero);
      expect(tapped, hasLength(1));
      expect(tapped.first.shippingSessionId, '77');

      // Terminated initial payload
      messagingGateway.initialMessage = const PushPayload(
        notificationId: 'notif-init-1',
        shippingSessionId: '99',
        checkpointSequence: 1,
      );
      final initial = await service.getInitialPayload();
      expect(initial?.shippingSessionId, '99');
      expect(initial?.checkpointSequence, 1);
    });
  });

  group('UnreadNotificationCountNotifier resume debounce', () {
    test('skips refresh within 30 seconds and refreshes after 30 seconds', () async {
      var now = DateTime(2026, 12, 28, 10, 0, 0);
      final repo = _FakeNotificationRepository()..unreadCountToReturn = 5;
      final notifier = UnreadNotificationCountNotifier(
        repo,
        clock: () => now,
      );

      await notifier.refreshIfStale();
      expect(repo.unreadCountCalls, 1);
      expect(notifier.state, 5);

      // 15 seconds later -> debounced
      now = now.add(const Duration(seconds: 15));
      await notifier.refreshIfStale();
      expect(repo.unreadCountCalls, 1);

      // 31 seconds after first fetch -> refreshes
      now = now.add(const Duration(seconds: 16));
      repo.unreadCountToReturn = 8;
      await notifier.refreshIfStale();
      expect(repo.unreadCountCalls, 2);
      expect(notifier.state, 8);
    });
  });
}

