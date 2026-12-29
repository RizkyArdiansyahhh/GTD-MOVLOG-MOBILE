import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/constants/app_constants.dart';
import 'core/router/app_router.dart';
import 'core/services/push_messaging_gateway.dart';
import 'core/theme/app_theme.dart';
import 'features/auth/domain/entities/auth_state.dart';
import 'features/auth/presentation/providers/auth_providers.dart';
import 'features/notifications/domain/entities/app_notification.dart';
import 'features/notifications/domain/notification_deep_link.dart';
import 'features/notifications/presentation/providers/notification_providers.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    await Firebase.initializeApp();
    FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);
  } catch (_) {
    // Best effort: allow app startup even if Firebase config is unavailable
  }
  runApp(const ProviderScope(child: GTDLogisticsApp()));
}

/// Root application widget for GTD Logistics Mobile App.
class GTDLogisticsApp extends StatelessWidget {
  const GTDLogisticsApp({super.key});

  @override
  Widget build(BuildContext context) {
    try {
      ProviderScope.containerOf(context, listen: false);
      return const _GTDAppRoot();
    } catch (_) {
      return const ProviderScope(child: _GTDAppRoot());
    }
  }
}

class _GTDAppRoot extends ConsumerStatefulWidget {
  const _GTDAppRoot();

  @override
  ConsumerState<_GTDAppRoot> createState() => _GTDAppRootState();
}

class _GTDAppRootState extends ConsumerState<_GTDAppRoot> {
  bool _initialPushHandled = false;
  PushPayload? _pendingInitialPayload;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _initPushNotifications();
    });
  }

  Future<void> _initPushNotifications() async {
    final pushService = ref.read(pushNotificationServiceProvider);
    await pushService.initialize(
      onForegroundReceived: (_) {
        if (!mounted) return;
        ref.read(unreadNotificationCountProvider.notifier).refresh();
        final inboxState = ref.read(notificationInboxProvider);
        if (inboxState.items.isNotEmpty) {
          ref.read(notificationInboxProvider.notifier).loadInitial();
        }
      },
      onNotificationTapped: _handlePushTap,
    );

    final initialPayload = await pushService.getInitialPayload();
    if (!mounted || initialPayload == null) return;

    final authState = ref.read(globalAuthProvider);
    if (authState.isInitializing) {
      _pendingInitialPayload = initialPayload;
    } else if (!_initialPushHandled) {
      _initialPushHandled = true;
      _handlePushTap(initialPayload);
    }
  }

  void _handlePushTap(PushPayload payload) {
    if (!mounted) return;
    final authState = ref.read(globalAuthProvider);
    if (authState.isAuthenticated && payload.notificationId != null) {
      ref
          .read(notificationInboxProvider.notifier)
          .markAsRead(payload.notificationId!);
    }

    final route = NotificationDeepLinkResolver.resolveRoute(
      payload: payload,
      userRoles: authState.user?.roles ?? const [],
      isAuthenticated: authState.isAuthenticated,
    );

    final router = ref.read(appRouterProvider);
    if (route.startsWith('/login')) {
      router.go(route);
    } else {
      router.push(route);
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<GlobalAuthState>(globalAuthProvider, (previous, next) {
      if (!_initialPushHandled &&
          _pendingInitialPayload != null &&
          !next.isInitializing) {
        final payload = _pendingInitialPayload!;
        _pendingInitialPayload = null;
        _initialPushHandled = true;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted) return;
          _handlePushTap(payload);
        });
      }
    });

    final router = ref.watch(appRouterProvider);
    return MaterialApp.router(
      title: AppConstants.appName,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      routerConfig: router,
    );
  }
}
