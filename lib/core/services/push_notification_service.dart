import 'dart:async';
import 'dart:io' show Platform;

import 'package:flutter/foundation.dart' show kIsWeb;

import '../../features/notifications/domain/entities/app_notification.dart';
import '../../features/notifications/domain/repositories/notification_repository.dart';
import 'push_messaging_gateway.dart';

/// Orchestrates FCM permission requests, Android channel setup, device registration,
/// token refresh, foreground local notifications, and tap callbacks.
///
/// Security note: Never logs raw FCM tokens.
class PushNotificationService {
  PushNotificationService({
    required PushMessagingGateway messagingGateway,
    required LocalNotificationGateway localNotificationGateway,
    required NotificationRepository notificationRepository,
    String? platformOverride,
    String? deviceNameOverride,
  }) : _messagingGateway = messagingGateway,
       _localNotificationGateway = localNotificationGateway,
       _notificationRepository = notificationRepository,
       _platformOverride = platformOverride,
       _deviceNameOverride = deviceNameOverride;

  static const String androidChannelId = 'gtd_shipping_updates';
  static const String androidChannelName = 'Update Pengiriman GTD';
  static const String androidChannelDescription =
      'Notifikasi sesi pengiriman dan penugasan PIC';

  final PushMessagingGateway _messagingGateway;
  final LocalNotificationGateway _localNotificationGateway;
  final NotificationRepository _notificationRepository;
  final String? _platformOverride;
  final String? _deviceNameOverride;

  String? _currentPushId;
  bool _listenersInitialized = false;
  bool _isAuthenticated = false;
  StreamSubscription<String>? _tokenRefreshSub;
  StreamSubscription<PushPayload>? _foregroundSub;
  StreamSubscription<PushPayload>? _openedAppSub;

  String? get currentPushId => _currentPushId;

  /// Resolves a deterministic collapse tag per `(event_code, shipping_session_id)`
  /// so repeated updates/re-assignments for the same session replace the existing
  /// Android notification banner instead of stacking duplicates.
  static String? resolveCollapseTag(PushPayload payload) {
    final event = payload.eventCode?.trim().toLowerCase() ?? '';
    final sessionId = payload.shippingSessionId?.trim() ?? '';
    if (event.isNotEmpty && sessionId.isNotEmpty) {
      return '$event:$sessionId';
    }
    return payload.notificationId;
  }

  String _resolvePlatform() {
    if (_platformOverride != null) return _platformOverride;
    if (kIsWeb) return 'web';
    try {
      if (Platform.isAndroid) return 'android';
      if (Platform.isIOS) return 'ios';
    } catch (_) {
      // Fallback for non-IO environments
    }
    return 'android';
  }

  String _resolveDeviceName() {
    if (_deviceNameOverride != null && _deviceNameOverride.trim().isNotEmpty) {
      return _deviceNameOverride.trim();
    }
    if (kIsWeb) return 'web-browser';
    try {
      return '${Platform.operatingSystem}-${Platform.localHostname}';
    } catch (_) {
      return 'flutter-device';
    }
  }

  /// Initializes local notification channel and FCM foreground/background/token listeners.
  Future<void> initialize({
    required void Function(PushPayload payload) onForegroundReceived,
    required void Function(PushPayload payload) onNotificationTapped,
  }) async {
    if (_listenersInitialized) return;
    _listenersInitialized = true;

    try {
      await _localNotificationGateway.initialize(
        channelId: androidChannelId,
        channelName: androidChannelName,
        channelDescription: androidChannelDescription,
        onSelectPayload: onNotificationTapped,
      );
    } catch (_) {
      // Best effort: avoid crashing app startup if local notification plugin unavailable
    }

    _foregroundSub = _messagingGateway.onForegroundMessage.listen((payload) async {
      final title = payload.title ?? 'Notifikasi GTD';
      final body = payload.body ?? 'Ada pembaruan sesi pengiriman.';
      final collapseTag = resolveCollapseTag(payload);
      final id = (collapseTag ?? '${DateTime.now().millisecondsSinceEpoch}')
          .hashCode
          .abs();

      try {
        await _localNotificationGateway.show(
          id: id,
          title: title,
          body: body,
          channelId: androidChannelId,
          channelName: androidChannelName,
          channelDescription: androidChannelDescription,
          payload: payload,
          tag: collapseTag,
        );
      } catch (_) {
        // Best effort local display
      }

      onForegroundReceived(payload);
    });

    _openedAppSub = _messagingGateway.onMessageOpenedApp.listen(
      onNotificationTapped,
    );

    _tokenRefreshSub = _messagingGateway.onTokenRefresh.listen((newToken) async {
      final trimmed = newToken.trim();
      if (trimmed.isEmpty) return;
      _currentPushId = trimmed;
      if (_isAuthenticated) {
        await _registerTokenBestEffort(trimmed);
      }
    });
  }

  /// Called AFTER login or restoreSession succeeds: requests notification permission
  /// (Android 13+ POST_NOTIFICATIONS) and registers the current FCM token with backend.
  Future<void> onAuthenticated() async {
    _isAuthenticated = true;
    try {
      await _messagingGateway.requestPermission();
      final token = await _messagingGateway.getToken();
      if (token != null && token.isNotEmpty) {
        _currentPushId = token;
        await _registerTokenBestEffort(token);
      }
    } catch (_) {
      // Best effort: never block login/restore when FCM or network is unavailable
    }
  }

  /// Returns the current FCM push token for logout payload and clears authenticated state.
  String? consumePushIdForLogout() {
    _isAuthenticated = false;
    return _currentPushId;
  }

  /// Checks whether the app was launched from a terminated state by tapping a push notification.
  Future<PushPayload?> getInitialPayload() async {
    try {
      return await _messagingGateway.getInitialMessage();
    } catch (_) {
      return null;
    }
  }

  Future<void> _registerTokenBestEffort(String token) async {
    try {
      await _notificationRepository.registerDevice(
        pushId: token,
        pushIdType: 'fcm_token',
        platform: _resolvePlatform(),
        deviceName: _resolveDeviceName(),
      );
    } catch (_) {
      // Best effort: retry happens on next login/restore/token refresh
    }
  }

  Future<void> dispose() async {
    await _tokenRefreshSub?.cancel();
    await _foregroundSub?.cancel();
    await _openedAppSub?.cancel();
  }
}

