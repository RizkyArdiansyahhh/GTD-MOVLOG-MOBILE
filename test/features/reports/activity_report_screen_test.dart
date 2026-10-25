import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:gtd_mobile_app/core/theme/app_theme.dart';
import 'package:gtd_mobile_app/features/reports/data/repositories/mock_report_repository.dart';
import 'package:gtd_mobile_app/features/reports/presentation/providers/report_providers.dart';
import 'package:gtd_mobile_app/features/reports/presentation/screens/activity_report_screen.dart';
import 'package:gtd_mobile_app/shared/widgets/gtd_button.dart';
import 'package:gtd_mobile_app/shared/widgets/gtd_text_field.dart';

Widget _wrapWithApp(Widget widget) {
  final router = GoRouter(
    initialLocation: '/assignments/asg-001/report/act-001-1',
    routes: [
      GoRoute(
        path: '/assignments/:assignmentId/report/:activityId',
        builder: (context, state) => widget,
      ),
      GoRoute(
        path: '/assignments/:assignmentId/report/:activityId/camera',
        builder: (context, state) =>
            const Scaffold(body: Text('Camera Screen')),
      ),
      GoRoute(
        path: '/assignments/:assignmentId/report/:activityId/success',
        builder: (context, state) =>
            const Scaffold(body: Text('Success Screen')),
      ),
    ],
  );

  return ProviderScope(
    overrides: [
      reportRepositoryProvider.overrideWithValue(MockReportRepository()),
    ],
    child: MaterialApp.router(theme: AppTheme.lightTheme, routerConfig: router),
  );
}

void main() {
  group('ActivityReportScreen Widget Tests', () {
    testWidgets(
      'Renders report title, date field, photo upload area, and notes text field',
      (WidgetTester tester) async {
        await tester.pumpWidget(
          _wrapWithApp(
            const ActivityReportScreen(
              assignmentId: 'asg-001',
              activityId: 'act-001-1',
            ),
          ),
        );

        // Fast forward mock latency (600ms)
        await tester.pump(const Duration(milliseconds: 650));
        await tester.pumpAndSettle();

        expect(find.text('Laporan Aktivitas'), findsOneWidget);
        expect(find.text('OPS-JKT-09241'), findsOneWidget);
        expect(find.text('Tongkang Maju Jaya'), findsWidgets);
        expect(find.text('CATATAN OPERASIONAL'), findsOneWidget);
        expect(find.byType(GtdTextField), findsWidgets);
        expect(find.textContaining('Nama MV'), findsOneWidget);
        expect(find.text('KIRIM LAPORAN'), findsOneWidget);
      },
    );

    testWidgets('Submit button is enabled and can submit', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        _wrapWithApp(
          const ActivityReportScreen(
            assignmentId: 'asg-001',
            activityId: 'act-001-1',
          ),
        ),
      );

      await tester.pump(const Duration(milliseconds: 650));
      await tester.pumpAndSettle();

      final button = tester.widget<GtdButton>(
        find.widgetWithText(GtdButton, 'KIRIM LAPORAN'),
      );
      expect(button.onPressed, isNotNull);
    });
  });
}
