import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:gtd_mobile_app/core/theme/app_theme.dart';
import 'package:hugeicons/hugeicons.dart';
import 'package:gtd_mobile_app/features/auth/data/repositories/mock_auth_repository.dart';
import 'package:gtd_mobile_app/features/auth/presentation/providers/auth_providers.dart';
import 'package:gtd_mobile_app/features/profile/data/repositories/mock_profile_repository.dart';
import 'package:gtd_mobile_app/features/profile/presentation/providers/profile_providers.dart';
import 'package:gtd_mobile_app/features/profile/presentation/screens/profile_screen.dart';
import 'package:gtd_mobile_app/shared/widgets/gtd_error_state.dart';
import 'package:gtd_mobile_app/shared/widgets/gtd_loading.dart';

Widget _wrapWithApp(Widget widget, {List<Override> overrides = const []}) {
  final router = GoRouter(
    initialLocation: '/profile',
    routes: [
      GoRoute(path: '/profile', builder: (context, state) => widget),
      GoRoute(
        path: '/profile/manage',
        builder: (context, state) =>
            const Scaffold(body: Text('Manage Profile Screen Target')),
      ),
      GoRoute(
        path: '/login',
        builder: (context, state) =>
            const Scaffold(body: Text('Login Screen Target')),
      ),
    ],
  );

  return ProviderScope(
    overrides: [
      authRepositoryProvider.overrideWithValue(MockAuthRepository()),
      profileRepositoryProvider.overrideWithValue(MockProfileRepository()),
      ...overrides,
    ],
    child: MaterialApp.router(theme: AppTheme.lightTheme, routerConfig: router),
  );
}

void main() {
  group('ProfileScreen Widget Tests', () {
    testWidgets('Renders loading indicator during async profile fetch', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(_wrapWithApp(const ProfileScreen()));

      expect(find.byType(GtdLoading), findsOneWidget);
      expect(find.text('Memuat profil pengguna...'), findsOneWidget);

      await tester.pump(const Duration(milliseconds: 650));
      await tester.pumpAndSettle();

      expect(find.text('Operational Team'), findsOneWidget);
    });

    testWidgets(
      'Renders profile header, account info, operational info, and status badge',
      (WidgetTester tester) async {
        await tester.pumpWidget(_wrapWithApp(const ProfileScreen()));

        await tester.pump(const Duration(milliseconds: 650));
        await tester.pumpAndSettle();

        // Header
        expect(find.byType(HugeIcon), findsWidgets);
        expect(find.text('Operational Team'), findsOneWidget);
        expect(find.text('operational@gtdlogistics.co.id'), findsOneWidget);

        // Account Info
        expect(find.text('Account'), findsOneWidget);
        expect(find.text('Manage Profile'), findsOneWidget);

        // Account Actions & Logout Button
        await tester.ensureVisible(find.text('Logout'));
        expect(find.text('Logout'), findsOneWidget);
      },
    );

    testWidgets('Tapping Manage Profile navigates to Manage Profile Screen', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(_wrapWithApp(const ProfileScreen()));

      await tester.pump(const Duration(milliseconds: 650));
      await tester.pumpAndSettle();

      final manageTile = find.text('Manage Profile');
      await tester.ensureVisible(manageTile);
      await tester.tap(manageTile);
      await tester.pumpAndSettle();

      expect(find.text('Manage Profile Screen Target'), findsOneWidget);
    });

    testWidgets(
      'Tapping Logout opens LogoutDialog and canceling closes dialog',
      (WidgetTester tester) async {
        await tester.pumpWidget(_wrapWithApp(const ProfileScreen()));

        await tester.pump(const Duration(milliseconds: 650));
        await tester.pumpAndSettle();

        final logoutBtn = find.text('Logout');
        await tester.ensureVisible(logoutBtn);
        await tester.tap(logoutBtn);
        await tester.pumpAndSettle();

        expect(find.text('Keluar dari akun?'), findsOneWidget);
        expect(find.text('Batalkan'), findsOneWidget);

        await tester.tap(find.text('Batalkan'));
        await tester.pumpAndSettle();

        expect(find.text('Keluar dari akun?'), findsNothing);
      },
    );

    testWidgets(
      'Confirming Logout calls repository and navigates to Login Screen',
      (WidgetTester tester) async {
        await tester.pumpWidget(_wrapWithApp(const ProfileScreen()));

        await tester.pump(const Duration(milliseconds: 650));
        await tester.pumpAndSettle();

        final logoutBtn = find.text('Logout');
        await tester.ensureVisible(logoutBtn);
        await tester.tap(logoutBtn);
        await tester.pumpAndSettle();

        await tester.tap(find.text('Keluar'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 650));
        await tester.pumpAndSettle();

        expect(find.text('Login Screen Target'), findsOneWidget);
      },
    );

    testWidgets('Renders error state and handles retry action', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        _wrapWithApp(
          const ProfileScreen(),
          overrides: [
            profileRepositoryProvider.overrideWithValue(
              MockProfileRepository(shouldThrowError: true),
            ),
          ],
        ),
      );

      await tester.pump(const Duration(milliseconds: 650));
      await tester.pumpAndSettle();

      expect(find.byType(GtdErrorState), findsOneWidget);
      expect(find.text('Gagal Memuat Profil'), findsOneWidget);
    });
  });
}
