import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gtd_mobile_app/core/theme/app_theme.dart';
import 'package:gtd_mobile_app/features/assignments/presentation/screens/assignment_list_screen.dart';
import 'package:gtd_mobile_app/features/profile/presentation/screens/profile_screen.dart';
import 'package:gtd_mobile_app/shared/widgets/gtd_bottom_nav_bar.dart';
import 'package:gtd_mobile_app/shared/widgets/main_navigation_shell.dart';

import 'package:gtd_mobile_app/features/assignments/data/repositories/mock_assignment_repository.dart';
import 'package:gtd_mobile_app/features/assignments/presentation/providers/assignment_providers.dart';
import 'package:gtd_mobile_app/features/dashboard/data/repositories/mock_dashboard_repository.dart';
import 'package:gtd_mobile_app/features/dashboard/presentation/providers/dashboard_providers.dart';
import 'package:gtd_mobile_app/features/profile/data/repositories/mock_profile_repository.dart';
import 'package:gtd_mobile_app/features/profile/presentation/providers/profile_providers.dart';

Widget _wrapWithApp(Widget widget) {
  return ProviderScope(
    overrides: [
      assignmentRepositoryProvider.overrideWithValue(
        MockAssignmentRepository(),
      ),
      dashboardRepositoryProvider.overrideWithValue(MockDashboardRepository()),
      profileRepositoryProvider.overrideWithValue(MockProfileRepository()),
    ],
    child: MaterialApp(theme: AppTheme.lightTheme, home: widget),
  );
}

void main() {
  group('MainNavigationShell & GtdBottomNavBar Widget Tests', () {
    testWidgets(
      'Renders bottom navigation bar with 3 tabs and defaults to Home / Dashboard',
      (WidgetTester tester) async {
        await tester.pumpWidget(_wrapWithApp(const MainNavigationShell()));

        // Verify GtdBottomNavBar renders
        expect(find.byType(GtdBottomNavBar), findsOneWidget);

        // Verify 3 icons render
        expect(find.byIcon(Icons.home_rounded), findsOneWidget);
        expect(find.byIcon(Icons.view_in_ar_outlined), findsOneWidget);
        expect(find.byIcon(Icons.person_outline_rounded), findsOneWidget);

        // Advance mock timer
        await tester.pump(const Duration(milliseconds: 650));
        await tester.pumpAndSettle();
      },
    );

    testWidgets('Switches to Shipments tab on second icon tap', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(_wrapWithApp(const MainNavigationShell()));

      // Advance initial tab timer
      await tester.pump(const Duration(milliseconds: 650));
      await tester.pumpAndSettle();

      // Tap Shipments tab (index 1)
      await tester.tap(find.byIcon(Icons.view_in_ar_outlined));
      await tester.pumpAndSettle();

      // Verify AssignmentListScreen renders
      expect(find.byType(AssignmentListScreen), findsOneWidget);
      expect(find.text('Daftar Shipment'), findsOneWidget);
    });

    testWidgets('Switches to Profile tab on third icon tap', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(_wrapWithApp(const MainNavigationShell()));

      // Advance initial tab timer
      await tester.pump(const Duration(milliseconds: 650));
      await tester.pumpAndSettle();

      // Tap Profile tab (index 2)
      await tester.tap(find.byIcon(Icons.person_outline_rounded));
      await tester.pump(const Duration(milliseconds: 650));
      await tester.pumpAndSettle();

      // Verify ProfileScreen renders
      expect(find.byType(ProfileScreen), findsOneWidget);
      expect(find.text('Profile'), findsOneWidget);
    });
  });
}
