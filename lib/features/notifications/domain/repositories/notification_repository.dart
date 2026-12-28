import '../entities/app_notification.dart';

/// Contract for Mobile Notification & Push Device API communication.
abstract class NotificationRepository {
  Future<NotificationPage> getNotifications({
    String? cursor,
    int limit = 20,
    bool unreadOnly = false,
  });

  Future<int> getUnreadCount();

  Future<int> markAsRead(String notificationId);

  Future<int> markAllAsRead();

  Future<void> registerDevice({
    required String pushId,
    String pushIdType = 'fcm_token',
    required String platform,
    String? deviceName,
  });

  Future<void> revokeDevice({required String pushId});
}

