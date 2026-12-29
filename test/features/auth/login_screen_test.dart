import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:gtd_mobile_app/core/constants/error_constants.dart';
import 'package:gtd_mobile_app/core/network/api_exception.dart';
import 'package:gtd_mobile_app/core/theme/app_icons.dart';
import 'package:gtd_mobile_app/core/theme/app_theme.dart';
import 'package:gtd_mobile_app/features/auth/data/repositories/mock_auth_repository.dart';
import 'package:gtd_mobile_app/features/auth/domain/entities/auth_session.dart';
import 'package:gtd_mobile_app/features/auth/domain/entities/auth_user.dart';
import 'package:gtd_mobile_app/features/auth/domain/repositories/auth_repository.dart';
import 'package:gtd_mobile_app/features/auth/presentation/providers/auth_providers.dart';
import 'package:gtd_mobile_app/features/auth/presentation/screens/login_screen.dart';
import 'package:gtd_mobile_app/shared/widgets/gtd_button.dart';
import 'package:gtd_mobile_app/shared/widgets/gtd_text_field.dart';

class _ConfigurableAuthRepository implements AuthRepository {
  _ConfigurableAuthRepository({this.errorToThrow});

  final Object? errorToThrow;

  @override
  Future<AuthSession?> restoreSession() async => null;

  @override
  Future<AuthSession> login(
    String email,
    String password, {
    String? deviceName,
  }) async {
    if (errorToThrow != null) {
      throw errorToThrow!;
    }
    return AuthSession(
      token: 'test-token',
      tokenType: 'Bearer',
      user: AuthUser(
        id: '1',
        name: 'Tester',
        email: email,
        roles: const ['field-worker'],
        status: 'active',
      ),
    );
  }

  @override
  Future<AuthUser> getCurrentUser() async {
    throw const ApiException(statusCode: 401, message: 'Unauthenticated.');
  }

  @override
  Future<void> logout() async {}
}

Widget _wrapWithApp(
  Widget widget, {
  AuthRepository? repository,
}) {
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
    overrides: [
      authRepositoryProvider.overrideWithValue(
        repository ?? MockAuthRepository(),
      ),
    ],
    child: MaterialApp.router(
      theme: AppTheme.lightTheme,
      routerConfig: router,
    ),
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

      final toggleIconButton = find.byIcon(AppIcons.visibilityOff);
      expect(toggleIconButton, findsOneWidget);

      await tester.tap(toggleIconButton);
      await tester.pump();

      expect(find.byIcon(AppIcons.visibility), findsOneWidget);
    });

    testWidgets('Displays validation error when submitting empty form', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(_wrapWithApp(const LoginScreen()));

      await tester.tap(find.text('Sign in'));
      await tester.pump();

      expect(find.text(ErrorConstants.emailRequired), findsOneWidget);
      expect(find.text(ErrorConstants.passwordRequired), findsOneWidget);
    });

    testWidgets('Displays strict email validation error when format is invalid', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(_wrapWithApp(const LoginScreen()));

      await tester.enterText(find.byType(TextFormField).at(0), 'budi');
      await tester.enterText(find.byType(TextFormField).at(1), 'secret123');
      await tester.tap(find.text('Sign in'));
      await tester.pump();

      expect(find.text(ErrorConstants.emailInvalid), findsOneWidget);
    });

    testWidgets(
      'Shows user-friendly invalid credentials banner and clears on edit',
      (WidgetTester tester) async {
        final repo = _ConfigurableAuthRepository(
          errorToThrow: const ApiException(
            statusCode: 422,
            message: 'The provided credentials are incorrect.',
          ),
        );

        await tester.pumpWidget(
          _wrapWithApp(const LoginScreen(), repository: repo),
        );

        await tester.enterText(
          find.byType(TextFormField).at(0),
          'driver@gtd.com',
        );
        await tester.enterText(find.byType(TextFormField).at(1), 'wrongpass');
        await tester.tap(find.text('Sign in'));
        await tester.pumpAndSettle();

        expect(find.text(ErrorConstants.invalidCredentialsTitle), findsOneWidget);
        expect(
          find.text(ErrorConstants.invalidCredentialsMessage),
          findsOneWidget,
        );

        // Editing email clears the stale error banner immediately
        await tester.enterText(
          find.byType(TextFormField).at(0),
          'driver2@gtd.com',
        );
        await tester.pump();

        expect(find.text(ErrorConstants.invalidCredentialsTitle), findsNothing);
      },
    );

    testWidgets('Shows inactive account banner when account is deactivated', (
      WidgetTester tester,
    ) async {
      final repo = _ConfigurableAuthRepository(
        errorToThrow: const ApiException(
          statusCode: 422,
          message:
              'Your account is currently deactivated. Please contact an Administrator.',
        ),
      );

      await tester.pumpWidget(
        _wrapWithApp(const LoginScreen(), repository: repo),
      );

      await tester.enterText(
        find.byType(TextFormField).at(0),
        'inactive@gtd.com',
      );
      await tester.enterText(find.byType(TextFormField).at(1), 'password');
      await tester.tap(find.text('Sign in'));
      await tester.pumpAndSettle();

      expect(find.text(ErrorConstants.inactiveAccountTitle), findsOneWidget);
      expect(find.text(ErrorConstants.inactiveAccountMessage), findsOneWidget);
    });

    testWidgets('Shows connection refused banner when server is unreachable', (
      WidgetTester tester,
    ) async {
      final repo = _ConfigurableAuthRepository(
        errorToThrow: const ApiException(
          message: ErrorConstants.connectionRefusedMessage,
          errorCode: ErrorConstants.codeConnectionRefused,
          isNetworkError: true,
        ),
      );

      await tester.pumpWidget(
        _wrapWithApp(const LoginScreen(), repository: repo),
      );

      await tester.enterText(
        find.byType(TextFormField).at(0),
        'driver@gtd.com',
      );
      await tester.enterText(find.byType(TextFormField).at(1), 'password');
      await tester.tap(find.text('Sign in'));
      await tester.pumpAndSettle();

      expect(find.text(ErrorConstants.connectionRefusedTitle), findsOneWidget);
      expect(
        find.text(ErrorConstants.connectionRefusedMessage),
        findsOneWidget,
      );
    });

    testWidgets('Shows session expired banner when global auth requires login', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(_wrapWithApp(const LoginScreen()));

      final element = tester.element(find.byType(LoginScreen));
      ProviderScope.containerOf(
        element,
      ).read(globalAuthProvider.notifier).markAuthRequired(
            message: '401 Token expired',
          );
      await tester.pumpAndSettle();

      expect(find.text(ErrorConstants.sessionExpiredTitle), findsOneWidget);
      expect(find.text(ErrorConstants.sessionExpiredMessage), findsOneWidget);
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
