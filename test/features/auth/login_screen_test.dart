import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:gtd_mobile_app/core/theme/app_theme.dart';
import 'package:gtd_mobile_app/features/auth/data/repositories/mock_auth_repository.dart';
import 'package:gtd_mobile_app/features/auth/presentation/providers/auth_providers.dart';
import 'package:gtd_mobile_app/features/auth/presentation/screens/login_screen.dart';
import 'package:gtd_mobile_app/shared/widgets/gtd_button.dart';
import 'package:gtd_mobile_app/shared/widgets/gtd_text_field.dart';

Widget _wrapWithApp(Widget widget) {
  final router = GoRouter(
    initialLocation: '/login',
    routes: [
      GoRoute(path: '/login', builder: (context, state) => widget),
      GoRoute(
        path: '/dashboard',
        builder: (context, state) =>
            const Scaffold(body: Text('Dashboard Screen')),
      ),
    ],
  );

  return ProviderScope(
    overrides: [authRepositoryProvider.overrideWithValue(MockAuthRepository())],
    child: MaterialApp.router(theme: AppTheme.lightTheme, routerConfig: router),
  );
}

void main() {
  group('LoginScreen Widget Tests', () {
    testWidgets(
      'Renders Login Screen header, input fields, Remember Me, and Sign in button',
      (WidgetTester tester) async {
        await tester.pumpWidget(_wrapWithApp(const LoginScreen()));

        expect(find.text('Welcome Back'), findsOneWidget);
        expect(find.text('Enter Email'), findsOneWidget);
        expect(find.text('Password'), findsOneWidget);
        expect(find.text('Remember me'), findsOneWidget);
        expect(find.text('Forgot Password'), findsOneWidget);
        expect(find.byType(GtdTextField), findsNWidgets(2));
        expect(find.byType(GtdButton), findsOneWidget);
        expect(find.text('Sign in'), findsOneWidget);
      },
    );

    testWidgets('Toggles password visibility on suffix icon tap', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(_wrapWithApp(const LoginScreen()));

      final toggleIconButton = find.byIcon(Icons.visibility_off_outlined);
      expect(toggleIconButton, findsOneWidget);

      await tester.tap(toggleIconButton);
      await tester.pump();

      expect(find.byIcon(Icons.visibility_outlined), findsOneWidget);
    });

    testWidgets('Displays validation error when submitting empty form', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(_wrapWithApp(const LoginScreen()));

      await tester.tap(find.text('Sign in'));
      await tester.pump();

      expect(find.text('Email or Username is required'), findsOneWidget);
      expect(find.text('Password is required'), findsOneWidget);
    });

    testWidgets(
      'Triggers login notifier and navigates to dashboard on successful submission',
      (WidgetTester tester) async {
        await tester.pumpWidget(_wrapWithApp(const LoginScreen()));

        await tester.enterText(
          find.byType(TextFormField).at(0),
          'driver@gtd.com',
        );
        await tester.enterText(find.byType(TextFormField).at(1), 'password123');

        await tester.tap(find.text('Sign in'));
        await tester.pump();

        expect(find.byType(CircularProgressIndicator), findsOneWidget);

        await tester.pump(const Duration(milliseconds: 650));
        await tester.pumpAndSettle();

        expect(find.text('Dashboard Screen'), findsOneWidget);
      },
    );
  });
}
