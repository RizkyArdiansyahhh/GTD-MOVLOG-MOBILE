/// Semantic category for visual presentation of a notification.
enum NotificationCategory {
  assigned,
  unassigned,
  updated,
  completed,
  created,
  general,
}

/// Domain entity representing an in-app notification returned by `/api/v1/notifications`.
class AppNotification {
  const AppNotification({
    required this.id,
    this.eventCode,
    required this.type,
    required this.title,
    this.assignmentNo,
    this.shippingSessionId,
    this.sessionCheckpointId,
    this.checkpointSequence,
    this.url,
    this.readAt,
    this.createdAt,
    this.createdAtHuman,
  });

  final String id;
  final String? eventCode;
  final String type;
  final String title;
  final String? assignmentNo;
  final String? shippingSessionId;
  final String? sessionCheckpointId;
  final int? checkpointSequence;
  final String? url;
  final DateTime? readAt;
  final DateTime? createdAt;
  final String? createdAtHuman;

  bool get isUnread => readAt == null;

  /// Resolves visual category from [eventCode] or legacy [type] strings.
  NotificationCategory get category {
    switch (eventCode?.toUpperCase()) {
      case 'SESSION_ASSIGNED':
        return NotificationCategory.assigned;
      case 'SESSION_UNASSIGNED':
        return NotificationCategory.unassigned;
      case 'SESSION_UPDATED':
        return NotificationCategory.updated;
      case 'SESSION_COMPLETED':
        return NotificationCategory.completed;
      case 'SESSION_CREATED':
        return NotificationCategory.created;
    }

    final lowerType = type.toLowerCase();
    if (lowerType.contains('unassigned')) {
      return NotificationCategory.unassigned;
    }
    if (lowerType.contains('assigned')) return NotificationCategory.assigned;
    if (lowerType.contains('shipment_completed') ||
        lowerType == 'session_completed') {
      return NotificationCategory.completed;
    }
    if (lowerType.contains('stage') || lowerType.contains('updated')) {
      return NotificationCategory.updated;
    }
    if (lowerType.contains('created')) return NotificationCategory.created;
    return NotificationCategory.general;
  }

  /// Short clean heading for inbox hierarchy and detail memo header.
  String get shortHeading {
    switch (category) {
      case NotificationCategory.assigned:
        return 'Penugasan Baru';
      case NotificationCategory.unassigned:
        return 'Penugasan Dicabut';
      case NotificationCategory.updated:
        return 'Pembaruan Tahap';
      case NotificationCategory.completed:
        return 'Pengiriman Selesai';
      case NotificationCategory.created:
        return 'Sesi Baru Dibuat';
      case NotificationCategory.general:
        return 'Notifikasi';
    }
  }

  AppNotification copyWith({DateTime? readAt}) {
    return AppNotification(
      id: id,
      eventCode: eventCode,
      type: type,
      title: title,
      assignmentNo: assignmentNo,
      shippingSessionId: shippingSessionId,
      sessionCheckpointId: sessionCheckpointId,
      checkpointSequence: checkpointSequence,
      url: url,
      readAt: readAt ?? this.readAt,
      createdAt: createdAt,
      createdAtHuman: createdAtHuman,
    );
  }

  PushPayload toPushPayload() {
    return PushPayload(
      notificationId: id,
      eventCode: eventCode,
      shippingSessionId: shippingSessionId,
      sessionCheckpointId: sessionCheckpointId,
      checkpointSequence: checkpointSequence,
      assignmentNo: assignmentNo,
      title: title,
    );
  }

  factory AppNotification.fromJson(Map<String, dynamic> json) {
    final rawSeq = json['checkpoint_sequence'];
    int? parsedSeq;
    if (rawSeq is int) {
      parsedSeq = rawSeq;
    } else if (rawSeq is String && rawSeq.trim().isNotEmpty) {
      parsedSeq = int.tryParse(rawSeq.trim());
    }

    String? nonEmpty(dynamic value) {
      if (value == null) return null;
      final str = value.toString().trim();
      return str.isEmpty ? null : str;
    }

    DateTime? parseDate(dynamic value) {
      final str = nonEmpty(value);
      return str == null ? null : DateTime.tryParse(str);
    }

    return AppNotification(
      id: (json['id'] ?? '').toString(),
      eventCode: nonEmpty(json['event_code']),
      type: nonEmpty(json['type']) ?? 'general',
      title: nonEmpty(json['title']) ?? 'Notifikasi',
      assignmentNo: nonEmpty(json['assignment_no']),
      shippingSessionId: nonEmpty(json['shipping_session_id']),
      sessionCheckpointId: nonEmpty(json['session_checkpoint_id']),
      checkpointSequence: parsedSeq,
      url: nonEmpty(json['url']),
      readAt: parseDate(json['read_at']),
      createdAt: parseDate(json['created_at']),
      createdAtHuman: nonEmpty(json['created_at_human']),
    );
  }
}

/// Cursor-paginated page returned by `GET /api/v1/notifications`.
class NotificationPage {
  const NotificationPage({
    required this.unreadCount,
    required this.items,
    this.nextCursor,
    required this.hasMore,
  });

  final int unreadCount;
  final List<AppNotification> items;
  final String? nextCursor;
  final bool hasMore;

  factory NotificationPage.fromJson(Map<String, dynamic> json) {
    final rawItems = json['items'];
    final parsedItems = <AppNotification>[];
    if (rawItems is List) {
      for (final entry in rawItems) {
        if (entry is Map<String, dynamic>) {
          parsedItems.add(AppNotification.fromJson(entry));
        } else if (entry is Map) {
          parsedItems.add(
            AppNotification.fromJson(Map<String, dynamic>.from(entry)),
          );
        }
      }
    }

    final rawCursor = json['next_cursor']?.toString().trim();

    return NotificationPage(
      unreadCount: (json['unread_count'] as num?)?.toInt() ?? 0,
      items: parsedItems,
      nextCursor: (rawCursor == null || rawCursor.isEmpty) ? null : rawCursor,
      hasMore: json['has_more'] == true,
    );
  }
}

/// Normalized push notification payload parsed from FCM data/notification maps.
/// Empty strings from FCM string-only maps are normalized to `null`.
class PushPayload {
  const PushPayload({
    this.notificationId,
    this.eventCode,
    this.shippingSessionId,
    this.sessionCheckpointId,
    this.checkpointSequence,
    this.assignmentNo,
    this.title,
    this.body,
  });

  final String? notificationId;
  final String? eventCode;
  final String? shippingSessionId;
  final String? sessionCheckpointId;
  final int? checkpointSequence;
  final String? assignmentNo;
  final String? title;
  final String? body;

  factory PushPayload.fromDataMap(
    Map<String, dynamic> data, {
    String? title,
    String? body,
  }) {
    String? nonEmpty(dynamic value) {
      if (value == null) return null;
      final str = value.toString().trim();
      return str.isEmpty ? null : str;
    }

    final seqStr = nonEmpty(data['checkpoint_sequence']);
    final parsedSeq = seqStr != null ? int.tryParse(seqStr) : null;

    return PushPayload(
      notificationId: nonEmpty(data['notification_id']),
      eventCode: nonEmpty(data['event_code']),
      shippingSessionId: nonEmpty(data['shipping_session_id']),
      sessionCheckpointId: nonEmpty(data['session_checkpoint_id']),
      checkpointSequence: (parsedSeq != null && parsedSeq > 0)
          ? parsedSeq
          : null,
      assignmentNo: nonEmpty(data['assignment_no']),
      title: nonEmpty(title) ?? nonEmpty(data['title']),
      body: nonEmpty(body) ?? nonEmpty(data['body']),
    );
  }

  Map<String, String> toStringMap() {
    return {
      'notification_id': notificationId ?? '',
      'event_code': eventCode ?? '',
      'shipping_session_id': shippingSessionId ?? '',
      'session_checkpoint_id': sessionCheckpointId ?? '',
      'checkpoint_sequence': checkpointSequence?.toString() ?? '',
      'assignment_no': assignmentNo ?? '',
    };
  }
}

