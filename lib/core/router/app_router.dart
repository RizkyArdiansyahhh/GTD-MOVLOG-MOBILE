import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/assignments/presentation/screens/assignment_detail_screen.dart';
import '../../features/assignments/presentation/screens/movement_detail_screen.dart';
import '../../features/auth/domain/entities/auth_state.dart';
import '../../features/auth/presentation/providers/auth_providers.dart';
import '../../features/auth/presentation/screens/login_screen.dart';
import '../../features/auth/presentation/screens/splash_screen.dart';
import '../../features/notifications/domain/entities/app_notification.dart';
import '../../features/notifications/domain/notification_deep_link.dart';
import '../../features/notifications/presentation/screens/notification_detail_screen.dart';
import '../../features/notifications/presentation/screens/notification_inbox_screen.dart';
import '../../features/profile/presentation/screens/about_us_screen.dart';
import '../../features/profile/presentation/screens/help_center_screen.dart';
import '../../features/profile/presentation/screens/language_selection_screen.dart';
import '../../features/profile/presentation/screens/manage_profile_screen.dart';
import '../../features/profile/presentation/screens/notification_settings_screen.dart';
import '../../features/profile/presentation/screens/password_security_screen.dart';
import '../../features/profile/presentation/screens/settings_screen.dart';
import '../../features/reports/presentation/screens/activity_report_screen.dart';
import '../../features/reports/presentation/screens/report_camera_screen.dart';
import '../../features/reports/presentation/screens/report_success_screen.dart';
import '../../shared/widgets/main_navigation_shell.dart';

/// Pure redirection function determining GoRouter navigation based on [GlobalAuthState].
String? appRouterRedirect(GlobalAuthState authState, GoRouterState state) {
  final location = state.matchedLocation;
  final isSplash = location == '/';
  final isLogin = location == '/login';
  final isAuthRoute = isSplash || isLogin;

  // 1. Initializing state: allow splash screen to render, do not prematurely redirect to login
  if (authState.isInitializing) {
    return isSplash ? null : '/';
  }

  // 2. Authenticated state: redirect away from auth routes (splash, login) to dashboard or redirect target
  if (authState.isAuthenticated) {
    if (isAuthRoute) {
      final redirectTarget = state.uri.queryParameters['redirect'];
      if (redirectTarget != null &&
          redirectTarget.isNotEmpty &&
          redirectTarget != '/' &&
          redirectTarget != '/login') {
        final roles = authState.user?.roles ?? const <String>[];
        if (redirectTarget.startsWith('/assignments/') &&
            roles.isNotEmpty &&
            !NotificationDeepLinkResolver.canOpenAssignmentDetail(roles)) {
          return '/notifications';
        }
        return redirectTarget;
      }
      return '/dashboard';
    }
    return null; // allow access to protected route
  }

  // 3. Unauthenticated / authRequired / sessionExpired / error:
  // Allow splash and login screens. Protect all other routes.
  if (isSplash || isLogin) {
    return null;
  }

  // User attempted to access a protected route without being authenticated:
  // Redirect to /login while preserving the intended destination in the query parameter.
  final target = state.uri.toString();
  return '/login?redirect=${Uri.encodeComponent(target)}';
}

/// Simple notifier used to refresh GoRouter when Riverpod auth state changes.
class RouterRefreshNotifier extends ChangeNotifier {
  void refresh() => notifyListeners();
}

/// Creates a [GoRouter] instance with optional reactive state binding.
GoRouter createAppRouter({
  GlobalAuthState Function()? getAuthState,
  Listenable? refreshListenable,
  String initialLocation = '/',
}) {
  return GoRouter(
    initialLocation: initialLocation,
    refreshListenable: refreshListenable,
    redirect: (BuildContext context, GoRouterState state) {
      final authState =
          getAuthState?.call() ?? const GlobalAuthState.unauthenticated();
      return appRouterRedirect(authState, state);
    },
    routes: <RouteBase>[
      GoRoute(
        path: '/',
        builder: (BuildContext context, GoRouterState state) {
          return const SplashScreen();
        },
      ),
      GoRoute(
        path: '/login',
        builder: (BuildContext context, GoRouterState state) {
          return const LoginScreen();
        },
      ),
      GoRoute(
        path: '/dashboard',
        builder: (BuildContext context, GoRouterState state) {
          return const MainNavigationShell(initialIndex: 0);
        },
      ),
      GoRoute(
        path: '/assignments',
        builder: (BuildContext context, GoRouterState state) {
          return const MainNavigationShell(initialIndex: 1);
        },
      ),
      GoRoute(
        path: '/history',
        builder: (BuildContext context, GoRouterState state) {
          return const MainNavigationShell(initialIndex: 2);
        },
      ),
      GoRoute(
        path: '/notifications',
        builder: (BuildContext context, GoRouterState state) {
          return const NotificationInboxScreen();
        },
        routes: [
          GoRoute(
            path: ':notificationId',
            builder: (BuildContext context, GoRouterState state) {
              final notificationId =
                  state.pathParameters['notificationId'] ?? '';
              final extra = state.extra;
              return NotificationDetailScreen(
                notificationId: notificationId,
                initialNotification: extra is AppNotification ? extra : null,
              );
            },
          ),
        ],
      ),
      GoRoute(
        path: '/assignments/:assignmentId',
        builder: (BuildContext context, GoRouterState state) {
          final assignmentId =
              state.pathParameters['assignmentId'] ?? 'asg-001';
          final stepParam = int.tryParse(
            state.uri.queryParameters['step'] ?? '',
          );
          return AssignmentDetailScreen(
            assignmentId: assignmentId,
            initialSequence: stepParam,
          );
        },
      ),
      GoRoute(
        path: '/sync',
        redirect: (BuildContext context, GoRouterState state) => '/dashboard',
      ),
      GoRoute(
        path: '/profile',
        builder: (BuildContext context, GoRouterState state) {
          return const MainNavigationShell(initialIndex: 3);
        },
      ),
      GoRoute(
        path: '/profile/manage',
        builder: (BuildContext context, GoRouterState state) {
          return const ManageProfileScreen();
        },
      ),
      GoRoute(
        path: '/profile/security',
        builder: (BuildContext context, GoRouterState state) {
          return const PasswordSecurityScreen();
        },
      ),
      GoRoute(
        path: '/profile/notifications',
        builder: (BuildContext context, GoRouterState state) {
          return const NotificationSettingsScreen();
        },
      ),
      GoRoute(
        path: '/profile/language',
        builder: (BuildContext context, GoRouterState state) {
          return const LanguageSelectionScreen();
        },
      ),
      GoRoute(
        path: '/profile/about',
        builder: (BuildContext context, GoRouterState state) {
          return const AboutUsScreen();
        },
      ),
      GoRoute(
        path: '/profile/help',
        builder: (BuildContext context, GoRouterState state) {
          return const HelpCenterScreen();
        },
      ),
      GoRoute(
        path: '/profile/settings',
        builder: (BuildContext context, GoRouterState state) {
          return const SettingsScreen();
        },
      ),
      GoRoute(
        path: '/assignments/:assignmentId/report/:activityId',
        builder: (BuildContext context, GoRouterState state) {
          final assignmentId =
              state.pathParameters['assignmentId'] ?? 'asg-001';
          final activityId = state.pathParameters['activityId'] ?? 'act-001-1';
          return ActivityReportScreen(
            assignmentId: assignmentId,
            activityId: activityId,
          );
        },
      ),
      GoRoute(
        path: '/assignments/:assignmentId/report/:activityId/camera',
        builder: (BuildContext context, GoRouterState state) {
          final assignmentId =
              state.pathParameters['assignmentId'] ?? 'asg-001';
          final activityId = state.pathParameters['activityId'] ?? 'act-001-1';
          return ReportCameraScreen(
            assignmentId: assignmentId,
            activityId: activityId,
          );
        },
      ),
      GoRoute(
        path: '/assignments/:assignmentId/report/:activityId/success',
        builder: (BuildContext context, GoRouterState state) {
          final assignmentId =
              state.pathParameters['assignmentId'] ?? 'asg-001';
          final activityId = state.pathParameters['activityId'] ?? 'act-001-1';
          return ReportSuccessScreen(
            assignmentId: assignmentId,
            activityId: activityId,
          );
        },
      ),
      GoRoute(
        path: '/assignments/:assignmentId/movements/:movementId',
        builder: (BuildContext context, GoRouterState state) {
          final movementId = state.pathParameters['movementId'] ?? 'mov-001';
          final extra = state.extra as Map<String, dynamic>? ?? {};
          final movementName =
              extra['movementName'] as String? ?? 'Armada $movementId';
          final movementType = extra['movementType'] as String? ?? 'TONGKANG';
          final sequence = extra['sequence'] as int? ?? 1;
          final parentMovementName = extra['parentMovementName'] as String?;
          final origin = extra['origin'] as String? ?? 'Mother Vessel A';
          final destination =
              extra['destination'] as String? ?? 'Pelabuhan Dumai';
          final quantityText = extra['quantityText'] as String? ?? '1,250 Ton';

          return MovementDetailScreen(
            movementId: movementId,
            movementName: movementName,
            movementType: movementType,
            sequence: sequence,
            parentMovementName: parentMovementName,
            origin: origin,
            destination: destination,
            quantityText: quantityText,
          );
        },
      ),
    ],
  );
}

/// Reactive provider for [GoRouter] observing [globalAuthProvider].
final appRouterProvider = Provider<GoRouter>((ref) {
  final refreshNotifier = RouterRefreshNotifier();
  ref.listen<GlobalAuthState>(globalAuthProvider, (_, __) {
    refreshNotifier.refresh();
  });

  return createAppRouter(
    getAuthState: () => ref.read(globalAuthProvider),
    refreshListenable: refreshNotifier,
  );
});

/// Default global router for static or fallback contexts.
final GoRouter appRouter = createAppRouter();
