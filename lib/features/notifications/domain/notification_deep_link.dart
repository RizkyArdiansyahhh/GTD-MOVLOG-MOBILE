import 'entities/app_notification.dart';

/// Pure deep-link resolver for push & inbox notifications.
class NotificationDeepLinkResolver {
  const NotificationDeepLinkResolver._();

  static const Set<String> _assignmentDetailRoles = {
    'field-worker',
    'field_worker',
    'field worker',
    'staff',
    'supervisor',
    'super-admin',
    'super_admin',
    'super admin',
  };

  /// Returns true if the user's roles allow opening the operational assignment detail screen.
  /// Customers and unrecognized roles are directed to the notification inbox instead.
  static bool canOpenAssignmentDetail(List<String> userRoles) {
    if (userRoles.isEmpty) return false;
    final normalized = userRoles.map((r) => r.trim().toLowerCase()).toSet();
    if (normalized.contains('customer')) {
      return false;
    }
    return normalized.any(_assignmentDetailRoles.contains);
  }

  /// Resolves the target route for a notification payload.
  ///
  /// Rules:
  /// - `SESSION_UNASSIGNED` → `/notifications` (even when `shipping_session_id` is populated).
  /// - Customer or roles without assignment detail screen → `/notifications`.
  /// - Missing `shipping_session_id` → `/notifications`.
  /// - Valid `shipping_session_id` → `/assignments/{shipping_session_id}`
  ///   with `?step={checkpoint_sequence}` ONLY when `checkpoint_sequence` is present (> 0).
  /// - When not authenticated → `/login?redirect={encodedTarget}` so login continues automatically.
  static String resolveRoute({
    required PushPayload payload,
    required List<String> userRoles,
    required bool isAuthenticated,
  }) {
    final isUnassigned =
        payload.eventCode?.trim().toUpperCase() == 'SESSION_UNASSIGNED';
    final sessionId = payload.shippingSessionId?.trim();
    String target;

    if (!isAuthenticated) {
      // Preserve intended session route when unauthenticated; role check runs again after login.
      if (!isUnassigned && sessionId != null && sessionId.isNotEmpty) {
        target = _buildAssignmentRoute(sessionId, payload.checkpointSequence);
      } else {
        target = '/notifications';
      }
      return '/login?redirect=${Uri.encodeComponent(target)}';
    }

    if (isUnassigned ||
        !canOpenAssignmentDetail(userRoles) ||
        sessionId == null ||
        sessionId.isEmpty) {
      return '/notifications';
    }

    return _buildAssignmentRoute(sessionId, payload.checkpointSequence);
  }

  static String _buildAssignmentRoute(String sessionId, int? sequence) {
    if (sequence != null && sequence > 0) {
      return '/assignments/$sessionId?step=$sequence';
    }
    return '/assignments/$sessionId';
  }
}

