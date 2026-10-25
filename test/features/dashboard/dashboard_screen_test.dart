import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gtd_mobile_app/core/theme/app_theme.dart';
import 'package:gtd_mobile_app/features/dashboard/data/repositories/mock_dashboard_repository.dart';
import 'package:gtd_mobile_app/features/dashboard/presentation/providers/dashboard_providers.dart';
import 'package:gtd_mobile_app/features/dashboard/presentation/screens/dashboard_screen.dart';
import 'package:gtd_mobile_app/shared/widgets/gtd_error_state.dart';
import 'package:gtd_mobile_app/shared/widgets/gtd_loading.dart';

import 'package:gtd_mobile_app/features/profile/data/repositories/mock_profile_repository.dart';
import 'package:gtd_mobile_app/features/profile/presentation/providers/profile_providers.dart';

Widget _wrapWithApp(Widget widget, {List<Override> overrides = const []}) {
  return ProviderScope(
    overrides: [
      profileRepositoryProvider.overrideWithValue(MockProfileRepository()),
      dashboardRepositoryProvider.overrideWithValue(MockDashboardRepository()),
      ...overrides,
    ],
    child: MaterialApp(theme: AppTheme.lightTheme, home: widget),
  );
}

void main() {
  group('DashboardScreen Widget Tests', () {
    testWidgets(
      'Renders Header, Greeting, Shift Badge, and Operations Summary cards',
      (WidgetTester tester) async {
        await tester.pumpWidget(_wrapWithApp(const DashboardScreen()));

        // Fast forward mock latency (600ms)
        await tester.pump(const Duration(milliseconds: 650));
        await tester.pumpAndSettle();

        // Verify Header Greeting & Mock User
        expect(find.text('Operational Team'), findsOneWidget);

        // Verify Sections
        expect(find.text('TUGAS AKTIF HARI INI'), findsOneWidget);
        expect(find.text('RINGKASAN KERJA'), findsOneWidget);
        expect(find.text('PENUGASAN TERBARU'), findsOneWidget);
        expect(find.text('Lihat Semua'), findsOneWidget);
      },
    );

    testWidgets('Renders loading indicator during async metrics fetch', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(_wrapWithApp(const DashboardScreen()));

      // Initially loading state is active
      expect(find.byType(GtdLoading), findsAtLeast(1));

      // Settle loading timer
      await tester.pump(const Duration(milliseconds: 650));
      await tester.pumpAndSettle();
    });

    testWidgets(
      'Renders error state and triggers retry when repository throws error',
      (WidgetTester tester) async {
        await tester.pumpWidget(
          _wrapWithApp(
            const DashboardScreen(),
            overrides: [
              dashboardRepositoryProvider.overrideWithValue(
                MockDashboardRepository(shouldThrowError: true),
              ),
            ],
          ),
        );

        await tester.pump(const Duration(milliseconds: 650));
        await tester.pumpAndSettle();

        // Verify error state card renders
        expect(find.byType(GtdErrorState), findsAtLeast(1));
        expect(find.text('Gagal Memuat Ringkasan'), findsOneWidget);

        // Tap retry button
        await tester.tap(find.text('Try Again').first, warnIfMissed: false);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 650));
        await tester.pumpAndSettle();

        // Verify error state card renders after failed retry
        expect(find.byType(GtdErrorState), findsAtLeast(1));
      },
    );
  });
}
