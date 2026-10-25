import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:gtd_mobile_app/core/theme/app_theme.dart';
import 'package:gtd_mobile_app/features/profile/presentation/screens/settings_screen.dart';

Widget _wrapWithApp(Widget widget) {
  final router = GoRouter(
    initialLocation: '/profile/settings',
    routes: [
      GoRoute(path: '/profile/settings', builder: (context, state) => widget),
      GoRoute(
        path: '/login',
        builder: (context, state) =>
            const Scaffold(body: Text('Login Screen Target')),
      ),
    ],
  );

  return ProviderScope(
    child: MaterialApp.router(theme: AppTheme.lightTheme, routerConfig: router),
  );
}

void main() {
  group('SettingsScreen Widget Tests', () {
    testWidgets(
      'Renders Pengaturan title, Appearance section, Notification switch, and App Version',
      (WidgetTester tester) async {
        await tester.pumpWidget(_wrapWithApp(const SettingsScreen()));

        expect(find.text('Pengaturan'), findsOneWidget);
        expect(find.text('TAMPILAN & NOTIFIKASI'), findsOneWidget);
        expect(find.text('System Default'), findsOneWidget);
        expect(find.byType(Switch), findsOneWidget);
        expect(find.text('v1.0.0-dev'), findsOneWidget);
        expect(find.text('Keluar dari Akun'), findsOneWidget);
      },
    );

    testWidgets('Toggling notification switch changes value', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(_wrapWithApp(const SettingsScreen()));

      final switchFinder = find.byType(Switch);
      expect(tester.widget<Switch>(switchFinder).value, isTrue);

      await tester.tap(switchFinder);
      await tester.pump();

      expect(tester.widget<Switch>(switchFinder).value, isFalse);
    });

    testWidgets('Tapping Logout in Settings opens LogoutDialog', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(_wrapWithApp(const SettingsScreen()));

      await tester.tap(find.text('Keluar dari Akun'));
      await tester.pumpAndSettle();

      expect(find.text('Keluar dari akun?'), findsOneWidget);
    });
  });
}
