import 'dart:async';
import 'dart:convert';
import 'dart:ui' show Color;

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

import '../../features/notifications/domain/entities/app_notification.dart';

/// Top-level background FCM handler required by firebase_messaging.
/// Must call Firebase.initializeApp() independently inside the background isolate.
@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  try {
    await Firebase.initializeApp();
  } catch (_) {
    // Best effort in background isolate if already initialized or config unavailable.
  }
}

/// Abstract gateway wrapping FirebaseMessaging so tests never touch real Firebase.
abstract class PushMessagingGateway {
  Future<bool> requestPermission();
  Future<String?> getToken();
  Stream<String> get onTokenRefresh;
  Stream<PushPayload> get onForegroundMessage;
  Stream<PushPayload> get onMessageOpenedApp;
  Future<PushPayload?> getInitialMessage();
}

/// Abstract gateway wrapping FlutterLocalNotificationsPlugin so tests stay isolated.
abstract class LocalNotificationGateway {
  Future<void> initialize({
    required String channelId,
    required String channelName,
    required String channelDescription,
    required void Function(PushPayload payload) onSelectPayload,
  });

  Future<void> show({
    required int id,
    required String title,
    required String body,
    required String channelId,
    required String channelName,
    required String channelDescription,
    required PushPayload payload,
    String? tag,
  });
}

/// Production FirebaseMessaging gateway.
/// Lazily accesses FirebaseMessaging.instance and checks Firebase.apps so
/// widget tests without Firebase initialization never crash.
class FirebasePushMessagingGateway implements PushMessagingGateway {
  FirebasePushMessagingGateway({FirebaseMessaging? messaging})
    : _injectedMessaging = messaging;

  final FirebaseMessaging? _injectedMessaging;

  bool get _isAvailable => _injectedMessaging != null || Firebase.apps.isNotEmpty;

  FirebaseMessaging get _messaging =>
      _injectedMessaging ?? FirebaseMessaging.instance;

  static PushPayload _mapRemoteMessage(RemoteMessage message) {
    return PushPayload.fromDataMap(
      message.data,
      title: message.notification?.title,
      body: message.notification?.body,
    );
  }

  @override
  Future<bool> requestPermission() async {
    if (!_isAvailable) return false;
    final settings = await _messaging.requestPermission(
      alert: true,
      badge: true,
      sound: true,
    );
    return settings.authorizationStatus == AuthorizationStatus.authorized ||
        settings.authorizationStatus == AuthorizationStatus.provisional;
  }

  @override
  Future<String?> getToken() async {
    if (!_isAvailable) return null;
    // Backend kreait/firebase-php targets FCM registration tokens (push_id_type='fcm_token');
    // firebase_messaging 17.x register()/onRegistered emits FID instead.
    // ignore: deprecated_member_use
    final token = await _messaging.getToken();
    if (token == null || token.trim().isEmpty) return null;
    return token.trim();
  }

  @override
  Stream<String> get onTokenRefresh => _isAvailable
      // ignore: deprecated_member_use
      ? _messaging.onTokenRefresh
      : const Stream<String>.empty();

  @override
  Stream<PushPayload> get onForegroundMessage => _isAvailable
      ? FirebaseMessaging.onMessage.map(_mapRemoteMessage)
      : const Stream<PushPayload>.empty();

  @override
  Stream<PushPayload> get onMessageOpenedApp => _isAvailable
      ? FirebaseMessaging.onMessageOpenedApp.map(_mapRemoteMessage)
      : const Stream<PushPayload>.empty();

  @override
  Future<PushPayload?> getInitialMessage() async {
    if (!_isAvailable) return null;
    final initial = await _messaging.getInitialMessage();
    if (initial == null) return null;
    return _mapRemoteMessage(initial);
  }
}

/// Production flutter_local_notifications gateway (v20.1.0 API).
class FlutterLocalNotificationGateway implements LocalNotificationGateway {
  FlutterLocalNotificationGateway({FlutterLocalNotificationsPlugin? plugin})
    : _plugin = plugin ?? FlutterLocalNotificationsPlugin();

  final FlutterLocalNotificationsPlugin _plugin;

  @override
  Future<void> initialize({
    required String channelId,
    required String channelName,
    required String channelDescription,
    required void Function(PushPayload payload) onSelectPayload,
  }) async {
    const androidInit = AndroidInitializationSettings('ic_stat_gtd');
    const initSettings = InitializationSettings(android: androidInit);

    await _plugin.initialize(
      settings: initSettings,
      onDidReceiveNotificationResponse: (NotificationResponse response) {
        final rawPayload = response.payload;
        if (rawPayload == null || rawPayload.isEmpty) return;
        try {
          final decoded = jsonDecode(rawPayload);
          if (decoded is Map) {
            onSelectPayload(
              PushPayload.fromDataMap(Map<String, dynamic>.from(decoded)),
            );
          }
        } catch (_) {
          // Ignore malformed local payload
        }
      },
    );

    final androidPlugin = _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    if (androidPlugin != null) {
      await androidPlugin.createNotificationChannel(
        AndroidNotificationChannel(
          channelId,
          channelName,
          description: channelDescription,
          importance: Importance.high,
        ),
      );
    }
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
    final androidDetails = AndroidNotificationDetails(
      channelId,
      channelName,
      channelDescription: channelDescription,
      icon: 'ic_stat_gtd',
      color: const Color(0xFF1C2D44),
      importance: Importance.high,
      priority: Priority.high,
      groupKey: channelId,
      styleInformation: BigTextStyleInformation(
        body,
        contentTitle: title,
      ),
      tag: tag,
    );

    await _plugin.show(
      id: id,
      title: title,
      body: body,
      notificationDetails: NotificationDetails(android: androidDetails),
      payload: jsonEncode(payload.toStringMap()),
    );
  }
}
