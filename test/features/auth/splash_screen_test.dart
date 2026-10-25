import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:gtd_mobile_app/core/theme/app_theme.dart';
import 'package:gtd_mobile_app/features/auth/presentation/screens/splash_screen.dart';

Widget _wrapWithApp(Widget widget) {
  final router = GoRouter(
    initialLocation: '/',
    routes: [
      GoRoute(path: '/', builder: (context, state) => widget),
      GoRoute(
        path: '/login',
        builder: (context, state) => const Scaffold(body: Text('Login Screen')),
      ),
    ],
  );

  return ProviderScope(
    child: MaterialApp.router(theme: AppTheme.lightTheme, routerConfig: router),
  );
}

void main() {
  testWidgets(
    'SplashScreen renders brand title, subtitle, and navigates on action tap',
    (WidgetTester tester) async {
      await tester.pumpWidget(_wrapWithApp(const SplashScreen()));

      expect(find.text('Global Trans Djaya'), findsOneWidget);
      expect(find.text('Register'), findsOneWidget);
      expect(find.text('Sign in'), findsOneWidget);

      await tester.tap(find.text('Sign in'));
      await tester.pumpAndSettle();

      expect(find.text('Login Screen'), findsOneWidget);
    },
  );
}
