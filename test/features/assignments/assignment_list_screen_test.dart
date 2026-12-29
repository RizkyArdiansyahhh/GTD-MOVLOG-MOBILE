import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:gtd_mobile_app/core/constants/error_constants.dart';
import 'package:gtd_mobile_app/core/theme/app_theme.dart';
import 'package:gtd_mobile_app/features/assignments/data/repositories/mock_assignment_repository.dart';
import 'package:gtd_mobile_app/features/assignments/domain/entities/assignment.dart';
import 'package:gtd_mobile_app/features/assignments/presentation/providers/assignment_providers.dart';
import 'package:gtd_mobile_app/features/assignments/presentation/screens/assignment_list_screen.dart';
import 'package:gtd_mobile_app/shared/widgets/gtd_empty_state.dart';
import 'package:gtd_mobile_app/shared/widgets/gtd_error_state.dart';
import 'package:gtd_mobile_app/shared/widgets/gtd_loading.dart';

Widget _wrapWithApp(Widget widget, {List<Override> overrides = const []}) {
  final router = GoRouter(
    initialLocation: '/assignments',
    routes: [
      GoRoute(path: '/assignments', builder: (context, state) => widget),
      GoRoute(
        path: '/assignments/:assignmentId',
        builder: (context, state) =>
            const Scaffold(body: Text('Assignment Detail Target')),
      ),
    ],
  );

  return ProviderScope(
    overrides: [
      assignmentRepositoryProvider.overrideWithValue(
        MockAssignmentRepository(),
      ),
      ...overrides,
    ],
    child: MaterialApp.router(theme: AppTheme.lightTheme, routerConfig: router),
  );
}

void main() {
  group('AssignmentListScreen Widget Tests', () {
    testWidgets(
      'Renders title, assignment cards, and navigates to Detail on tap',
      (WidgetTester tester) async {
        await tester.pumpWidget(_wrapWithApp(const AssignmentListScreen()));

        // Fast forward mock latency (600ms)
        await tester.pump(const Duration(milliseconds: 650));
        await tester.pumpAndSettle();

        // Verify Header & Assignment Number
        expect(find.text('Daftar Shipment'), findsOneWidget);
        expect(find.text('OPS-JKT-09241'), findsOneWidget);

        // Tap assignment card and verify navigation to Assignment Detail Target
        await tester.tap(find.text('OPS-JKT-09241'));
        await tester.pumpAndSettle();

        expect(find.text('Assignment Detail Target'), findsOneWidget);
      },
    );

    testWidgets('Renders loading indicator during async fetch', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(_wrapWithApp(const AssignmentListScreen()));

      expect(find.byType(GtdLoading), findsOneWidget);
      expect(
        find.text('Memuat daftar assignment operasional...'),
        findsOneWidget,
      );

      await tester.pump(const Duration(milliseconds: 650));
      await tester.pumpAndSettle();

      expect(find.text('OPS-JKT-09241'), findsOneWidget);
    });

    testWidgets('Renders empty state when assignments list is empty', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        _wrapWithApp(
          const AssignmentListScreen(),
          overrides: [
            assignmentRepositoryProvider.overrideWithValue(
              MockAssignmentRepository(shouldReturnEmptyList: true),
            ),
          ],
        ),
      );

      await tester.pump(const Duration(milliseconds: 650));
      await tester.pumpAndSettle();

      expect(find.byType(GtdEmptyState), findsOneWidget);
      expect(find.text('Tidak Ada Tugas'), findsOneWidget);
    });

    testWidgets('Renders error state and handles retry action', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        _wrapWithApp(
          const AssignmentListScreen(),
          overrides: [
            assignmentRepositoryProvider.overrideWithValue(
              MockAssignmentRepository(shouldThrowError: true),
            ),
          ],
        ),
      );

      await tester.pump(const Duration(milliseconds: 650));
      await tester.pumpAndSettle();

      expect(find.byType(GtdErrorState), findsOneWidget);
      expect(find.text(ErrorConstants.networkUnavailableTitle), findsOneWidget);

      // Tap retry button
      await tester.tap(find.text('Try Again').first);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 650));
      await tester.pumpAndSettle();

      expect(find.byType(GtdErrorState), findsOneWidget);
    });

    testWidgets('Groups completed shipments at the bottom with a divider line', (
      WidgetTester tester,
    ) async {
      final mixedAssignments = [
        const Assignment(
          id: 'asg-active',
          assignmentNumber: 'OPS-JKT-09241',
          title: 'Active Shipment',
          location: 'Tanjung Priok',
          status: 'in_transit',
          activities: [],
        ),
        const Assignment(
          id: 'asg-completed',
          assignmentNumber: 'LOG-SBY-8812',
          title: 'Completed Shipment',
          location: 'Surabaya',
          status: 'delivered',
          activities: [],
        ),
      ];

      await tester.pumpWidget(
        _wrapWithApp(
          const AssignmentListScreen(),
          overrides: [
            assignmentListProvider.overrideWith(
              (ref) => Future.value(mixedAssignments),
            ),
          ],
        ),
      );

      await tester.pumpAndSettle();

      // Verify divider line with 'Selesai' label is rendered
      expect(
        find.byKey(const ValueKey('completed_section_divider')),
        findsOneWidget,
      );

      // Verify active shipment appears above divider, and completed appears below
      final activePos = tester.getTopLeft(find.text('OPS-JKT-09241'));
      final dividerPos = tester.getTopLeft(
        find.byKey(const ValueKey('completed_section_divider')),
      );
      final completedPos = tester.getTopLeft(find.text('LOG-SBY-8812'));

      expect(activePos.dy, lessThan(dividerPos.dy));
      expect(dividerPos.dy, lessThan(completedPos.dy));
    });
  });
}
