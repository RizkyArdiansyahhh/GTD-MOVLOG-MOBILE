import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/services/push_messaging_gateway.dart';
import '../../../../core/services/push_notification_service.dart';
import '../../../../core/sync/sync_providers.dart';
import '../../data/repositories/online_notification_repository.dart';
import '../../domain/entities/app_notification.dart';
import '../../domain/repositories/notification_repository.dart';

/// Provider for [NotificationRepository] backed by Laravel Sanctum API.
final notificationRepositoryProvider = Provider<NotificationRepository>((ref) {
  final apiClient = ref.watch(apiClientProvider);
  return OnlineNotificationRepository(apiClient);
});

/// Provider for [PushMessagingGateway] (overrideable with fake in tests).
final pushMessagingGatewayProvider = Provider<PushMessagingGateway>((ref) {
  return FirebasePushMessagingGateway();
});

/// Provider for [LocalNotificationGateway] (overrideable with fake in tests).
final localNotificationGatewayProvider = Provider<LocalNotificationGateway>((
  ref,
) {
  return FlutterLocalNotificationGateway();
});

/// Provider for [PushNotificationService].
final pushNotificationServiceProvider = Provider<PushNotificationService>((
  ref,
) {
  final service = PushNotificationService(
    messagingGateway: ref.watch(pushMessagingGatewayProvider),
    localNotificationGateway: ref.watch(localNotificationGatewayProvider),
    notificationRepository: ref.watch(notificationRepositoryProvider),
  );
  ref.onDispose(() {
    service.dispose();
  });
  return service;
});

/// Manages unread notification badge count with 30-second resume debounce.
class UnreadNotificationCountNotifier extends StateNotifier<int> {
  UnreadNotificationCountNotifier(
    this._repository, {
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now,
       super(0);

  final NotificationRepository _repository;
  final DateTime Function() _clock;
  DateTime? _lastFetchedAt;
  bool _isFetching = false;

  static const Duration defaultDebounce = Duration(seconds: 30);

  /// Immediately fetches latest unread count from server.
  Future<void> refresh() async {
    if (_isFetching) return;
    _isFetching = true;
    try {
      final count = await _repository.getUnreadCount();
      if (!mounted) return;
      state = count < 0 ? 0 : count;
      _lastFetchedAt = _clock();
    } catch (_) {
      // Best effort: keep previous count when offline or failing
    } finally {
      _isFetching = false;
    }
  }

  /// Refreshes unread count only if at least [debounce] has elapsed since last fetch.
  Future<void> refreshIfStale({Duration debounce = defaultDebounce}) async {
    final last = _lastFetchedAt;
    if (last != null && _clock().difference(last) < debounce) {
      return;
    }
    await refresh();
  }

  /// Synchronizes count directly (e.g., from inbox response or mark-read response).
  void setCount(int count) {
    state = count < 0 ? 0 : count;
    _lastFetchedAt = _clock();
  }

  /// Optimistically decrements unread count by 1.
  void decrement() {
    if (state > 0) {
      state = state - 1;
    }
  }

  /// Resets unread state on logout.
  void reset() {
    state = 0;
    _lastFetchedAt = null;
  }
}

/// Provider for unread notification badge count.
final unreadNotificationCountProvider =
    StateNotifierProvider<UnreadNotificationCountNotifier, int>((ref) {
      final repo = ref.watch(notificationRepositoryProvider);
      return UnreadNotificationCountNotifier(repo);
    });

/// Immutable state for the notification inbox screen.
class NotificationInboxState {
  const NotificationInboxState({
    this.items = const [],
    this.unreadCount = 0,
    this.nextCursor,
    this.hasMore = false,
    this.unreadOnly = false,
    this.isLoading = false,
    this.isLoadingMore = false,
    this.isMarkingAllRead = false,
    this.errorMessage,
  });

  final List<AppNotification> items;
  final int unreadCount;
  final String? nextCursor;
  final bool hasMore;
  final bool unreadOnly;
  final bool isLoading;
  final bool isLoadingMore;
  final bool isMarkingAllRead;
  final String? errorMessage;

  NotificationInboxState copyWith({
    List<AppNotification>? items,
    int? unreadCount,
    String? nextCursor,
    bool clearNextCursor = false,
    bool? hasMore,
    bool? unreadOnly,
    bool? isLoading,
    bool? isLoadingMore,
    bool? isMarkingAllRead,
    String? errorMessage,
    bool clearError = false,
  }) {
    return NotificationInboxState(
      items: items ?? this.items,
      unreadCount: unreadCount ?? this.unreadCount,
      nextCursor: clearNextCursor ? null : (nextCursor ?? this.nextCursor),
      hasMore: hasMore ?? this.hasMore,
      unreadOnly: unreadOnly ?? this.unreadOnly,
      isLoading: isLoading ?? this.isLoading,
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
      isMarkingAllRead: isMarkingAllRead ?? this.isMarkingAllRead,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }
}

/// StateNotifier managing cursor-paginated notification inbox and filters.
class NotificationInboxNotifier extends StateNotifier<NotificationInboxState> {
  NotificationInboxNotifier(
    this._repository, {
    void Function(int count)? onUnreadCountChanged,
  }) : _onUnreadCountChanged = onUnreadCountChanged,
       super(const NotificationInboxState());

  final NotificationRepository _repository;
  final void Function(int count)? _onUnreadCountChanged;

  static const int defaultPageSize = 20;

  /// Loads the first page of notifications (pull-to-refresh or initial load).
  Future<void> loadInitial({bool? unreadOnly}) async {
    final targetUnreadOnly = unreadOnly ?? state.unreadOnly;
    state = state.copyWith(
      unreadOnly: targetUnreadOnly,
      isLoading: true,
      isLoadingMore: false,
      clearError: true,
    );

    try {
      final page = await _repository.getNotifications(
        unreadOnly: targetUnreadOnly,
        limit: defaultPageSize,
      );
      if (!mounted) return;
      state = state.copyWith(
        items: page.items,
        unreadCount: page.unreadCount,
        nextCursor: page.nextCursor,
        clearNextCursor: page.nextCursor == null,
        hasMore: page.hasMore,
        isLoading: false,
        clearError: true,
      );
      _onUnreadCountChanged?.call(page.unreadCount);
    } catch (e) {
      if (!mounted) return;
      state = state.copyWith(
        isLoading: false,
        errorMessage: 'Gagal memuat notifikasi. Periksa koneksi Anda.',
      );
    }
  }

  /// Loads the next cursor page and appends deduplicated notifications.
  Future<void> loadMore() async {
    if (state.isLoading ||
        state.isLoadingMore ||
        !state.hasMore ||
        state.nextCursor == null) {
      return;
    }

    state = state.copyWith(isLoadingMore: true, clearError: true);

    try {
      final page = await _repository.getNotifications(
        cursor: state.nextCursor,
        unreadOnly: state.unreadOnly,
        limit: defaultPageSize,
      );
      if (!mounted) return;

      final existingIds = state.items.map((n) => n.id).toSet();
      final merged = [
        ...state.items,
        ...page.items.where((n) => !existingIds.contains(n.id)),
      ];

      state = state.copyWith(
        items: merged,
        unreadCount: page.unreadCount,
        nextCursor: page.nextCursor,
        clearNextCursor: page.nextCursor == null,
        hasMore: page.hasMore,
        isLoadingMore: false,
      );
      _onUnreadCountChanged?.call(page.unreadCount);
    } catch (_) {
      if (!mounted) return;
      state = state.copyWith(isLoadingMore: false);
    }
  }

  /// Switches between 'Semua' (`false`) and 'Belum dibaca' (`true`).
  Future<void> setUnreadOnly(bool unreadOnly) async {
    if (state.unreadOnly == unreadOnly && state.items.isNotEmpty) {
      return;
    }
    await loadInitial(unreadOnly: unreadOnly);
  }

  /// Marks a single notification as read optimistically and syncs with server.
  Future<void> markAsRead(String id) async {
    final targetIndex = state.items.indexWhere((item) => item.id == id);
    final wasUnread =
        targetIndex >= 0 && state.items[targetIndex].isUnread;

    if (wasUnread) {
      final now = DateTime.now();
      final updatedItems = state.unreadOnly
          ? state.items.where((item) => item.id != id).toList()
          : state.items
                .map((item) => item.id == id ? item.copyWith(readAt: now) : item)
                .toList();
      final optimisticCount = (state.unreadCount - 1).clamp(0, 999999);
      state = state.copyWith(
        items: updatedItems,
        unreadCount: optimisticCount,
      );
      _onUnreadCountChanged?.call(optimisticCount);
    }

    try {
      final serverUnread = await _repository.markAsRead(id);
      if (!mounted) return;
      state = state.copyWith(unreadCount: serverUnread);
      _onUnreadCountChanged?.call(serverUnread);
    } catch (_) {
      // Best effort: keep optimistic UI; next refresh reconciles with server
    }
  }

  /// Marks all notifications as read.
  Future<void> markAllAsRead() async {
    if (state.isMarkingAllRead) return;
    state = state.copyWith(isMarkingAllRead: true);

    try {
      await _repository.markAllAsRead();
      if (!mounted) return;
      final now = DateTime.now();
      final updatedItems = state.unreadOnly
          ? const <AppNotification>[]
          : state.items
                .map((item) => item.isUnread ? item.copyWith(readAt: now) : item)
                .toList();

      state = state.copyWith(
        items: updatedItems,
        unreadCount: 0,
        isMarkingAllRead: false,
      );
      _onUnreadCountChanged?.call(0);
    } catch (_) {
      if (!mounted) return;
      state = state.copyWith(isMarkingAllRead: false);
    }
  }

  /// Clears inbox state on logout.
  void reset() {
    state = const NotificationInboxState();
  }
}

/// Provider for [NotificationInboxNotifier].
final notificationInboxProvider =
    StateNotifierProvider<NotificationInboxNotifier, NotificationInboxState>((
      ref,
    ) {
      final repo = ref.watch(notificationRepositoryProvider);
      return NotificationInboxNotifier(
        repo,
        onUnreadCountChanged: (count) {
          ref.read(unreadNotificationCountProvider.notifier).setCount(count);
        },
      );
    });
