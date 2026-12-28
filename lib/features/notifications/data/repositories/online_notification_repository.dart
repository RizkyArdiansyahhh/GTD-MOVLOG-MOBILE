import '../../../../core/network/api_client.dart';
import '../../../../core/network/api_exception.dart';
import '../../domain/entities/app_notification.dart';
import '../../domain/repositories/notification_repository.dart';

/// REST API implementation of [NotificationRepository] backed by Sanctum `/api/v1/notifications` & `/api/v1/devices`.
class OnlineNotificationRepository implements NotificationRepository {
  OnlineNotificationRepository(this._apiClient);

  final ApiClient _apiClient;

  @override
  Future<NotificationPage> getNotifications({
    String? cursor,
    int limit = 20,
    bool unreadOnly = false,
  }) async {
    final query = <String, dynamic>{
      'limit': limit,
      if (unreadOnly) 'unread_only': 1,
      if (cursor != null && cursor.isNotEmpty) 'cursor': cursor,
    };

    final response = await _apiClient.get<Map<String, dynamic>>(
      '/notifications',
      queryParameters: query,
    );

    if (!response.success || response.data == null) {
      throw ApiException(
        message: response.message.isNotEmpty
            ? response.message
            : 'Gagal memuat daftar notifikasi.',
      );
    }

    return NotificationPage.fromJson(response.data!);
  }

  @override
  Future<int> getUnreadCount() async {
    final response = await _apiClient.get<Map<String, dynamic>>(
      '/notifications/unread-count',
    );

    if (!response.success || response.data == null) {
      throw ApiException(
        message: response.message.isNotEmpty
            ? response.message
            : 'Gagal memuat jumlah notifikasi belum dibaca.',
      );
    }

    return (response.data!['unread_count'] as num?)?.toInt() ?? 0;
  }

  @override
  Future<int> markAsRead(String notificationId) async {
    final response = await _apiClient.post<Map<String, dynamic>>(
      '/notifications/$notificationId/read',
    );

    if (!response.success) {
      throw ApiException(
        message: response.message.isNotEmpty
            ? response.message
            : 'Gagal menandai notifikasi dibaca.',
      );
    }

    return (response.data?['unread_count'] as num?)?.toInt() ?? 0;
  }

  @override
  Future<int> markAllAsRead() async {
    final response = await _apiClient.post<Map<String, dynamic>>(
      '/notifications/read-all',
    );

    if (!response.success) {
      throw ApiException(
        message: response.message.isNotEmpty
            ? response.message
            : 'Gagal menandai semua notifikasi dibaca.',
      );
    }

    return (response.data?['unread_count'] as num?)?.toInt() ?? 0;
  }

  @override
  Future<void> registerDevice({
    required String pushId,
    String pushIdType = 'fcm_token',
    required String platform,
    String? deviceName,
  }) async {
    final response = await _apiClient.post<Map<String, dynamic>>(
      '/devices',
      data: {
        'push_id': pushId,
        'push_id_type': pushIdType,
        'platform': platform,
        if (deviceName != null && deviceName.trim().isNotEmpty)
          'device_name': deviceName.trim(),
      },
    );

    if (!response.success) {
      throw ApiException(
        message: response.message.isNotEmpty
            ? response.message
            : 'Gagal mendaftarkan perangkat notifikasi.',
      );
    }
  }

  @override
  Future<void> revokeDevice({required String pushId}) async {
    await _apiClient.delete<Map<String, dynamic>>(
      '/devices',
      data: {'push_id': pushId},
    );
  }
}

