import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gtd_mobile_app/core/theme/app_icons.dart';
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
      'Renders bottom navigation bar with 3 Online-Only tabs and defaults to Home / Dashboard',
      (WidgetTester tester) async {
        await tester.pumpWidget(_wrapWithApp(const MainNavigationShell()));

        // Verify GtdBottomNavBar renders
        expect(find.byType(GtdBottomNavBar), findsOneWidget);

        // Verify 3 icons and labels render without Sync tab
        expect(
          find.descendant(
            of: find.byType(GtdBottomNavBar),
            matching: find.byIcon(AppIcons.home),
          ),
          findsOneWidget,
        );
        expect(
          find.descendant(
            of: find.byType(GtdBottomNavBar),
            matching: find.byIcon(AppIcons.tasks),
          ),
          findsOneWidget,
        );
        expect(
          find.descendant(
            of: find.byType(GtdBottomNavBar),
            matching: find.byIcon(AppIcons.sync),
          ),
          findsNothing,
        );
        expect(
          find.descendant(
            of: find.byType(GtdBottomNavBar),
            matching: find.byIcon(AppIcons.profile),
          ),
          findsOneWidget,
        );
        expect(find.text('Home'), findsOneWidget);
        expect(find.text('Tugas'), findsWidgets);
        expect(find.text('Sinkronisasi'), findsNothing);
        expect(find.text('Profil'), findsOneWidget);

        // Advance mock timer
        await tester.pump(const Duration(milliseconds: 650));
        await tester.pumpAndSettle();
      },
    );

    testWidgets('Switches to Tugas / Shipments tab on second icon tap', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(_wrapWithApp(const MainNavigationShell()));

      // Advance initial tab timer
      await tester.pump(const Duration(milliseconds: 650));
      await tester.pumpAndSettle();

      // Tap Tugas tab (index 1)
      await tester.tap(
        find.descendant(
          of: find.byType(GtdBottomNavBar),
          matching: find.byIcon(AppIcons.tasks),
        ),
      );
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
      await tester.tap(
        find.descendant(
          of: find.byType(GtdBottomNavBar),
          matching: find.byIcon(AppIcons.profile),
        ),
      );
      await tester.pump(const Duration(milliseconds: 650));
      await tester.pumpAndSettle();

      // Verify ProfileScreen renders
      expect(find.byType(ProfileScreen), findsOneWidget);
      expect(find.text('Profile'), findsOneWidget);
    });
  });
}
