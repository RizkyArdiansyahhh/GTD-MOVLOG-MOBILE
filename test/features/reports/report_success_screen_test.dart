import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:gtd_mobile_app/core/theme/app_theme.dart';
import 'package:gtd_mobile_app/features/reports/presentation/screens/report_success_screen.dart';

Widget _wrapWithApp(Widget widget) {
  final router = GoRouter(
    initialLocation: '/assignments/asg-001/report/act-001-1/success',
    routes: [
      GoRoute(
        path: '/assignments/:assignmentId/report/:activityId/success',
        builder: (context, state) => widget,
      ),
      GoRoute(
        path: '/dashboard',
        builder: (context, state) =>
            const Scaffold(body: Text('Dashboard Screen')),
      ),
      GoRoute(
        path: '/assignments',
        builder: (context, state) =>
            const Scaffold(body: Text('Assignments Screen')),
      ),
    ],
  );

  return ProviderScope(
    child: MaterialApp.router(theme: AppTheme.lightTheme, routerConfig: router),
  );
}

void main() {
  group('ReportSuccessScreen Widget Tests', () {
    testWidgets(
      'Renders success message, summary card, and dashboard CTA button',
      (WidgetTester tester) async {
        await tester.pumpWidget(
          _wrapWithApp(
            const ReportSuccessScreen(
              assignmentId: 'asg-001',
              activityId: 'act-001-1',
            ),
          ),
        );

        expect(find.text('Laporan Berhasil Terkirim'), findsOneWidget);
        expect(find.text('RINGKASAN LAPORAN'), findsOneWidget);
        expect(find.text('Unloading Process'), findsOneWidget);
        expect(find.text('KEMBALI KE DASHBOARD'), findsOneWidget);
        expect(find.text('LIHAT DETAIL LAPORAN'), findsOneWidget);
      },
    );

    testWidgets('Tapping KEMBALI KE DASHBOARD navigates to dashboard', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        _wrapWithApp(
          const ReportSuccessScreen(
            assignmentId: 'asg-001',
            activityId: 'act-001-1',
          ),
        ),
      );

      await tester.tap(find.text('KEMBALI KE DASHBOARD'));
      await tester.pumpAndSettle();

      expect(find.text('Dashboard Screen'), findsOneWidget);
    });
  });
}
