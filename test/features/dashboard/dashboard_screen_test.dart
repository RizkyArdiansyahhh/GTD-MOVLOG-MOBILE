import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gtd_mobile_app/core/constants/error_constants.dart';
import 'package:gtd_mobile_app/core/network/connectivity/connectivity_providers.dart';
import 'package:gtd_mobile_app/core/network/connectivity/connectivity_source.dart';
import 'package:gtd_mobile_app/core/network/connectivity/connectivity_status.dart';
import 'package:gtd_mobile_app/core/theme/app_colors.dart';
import 'package:gtd_mobile_app/core/theme/app_theme.dart';
import 'package:gtd_mobile_app/features/assignments/data/repositories/mock_assignment_repository.dart';
import 'package:gtd_mobile_app/features/assignments/presentation/providers/assignment_providers.dart';
import 'package:gtd_mobile_app/features/dashboard/data/repositories/mock_dashboard_repository.dart';
import 'package:gtd_mobile_app/features/dashboard/presentation/providers/dashboard_providers.dart';
import 'package:gtd_mobile_app/features/dashboard/presentation/screens/dashboard_screen.dart';
import 'package:gtd_mobile_app/features/dashboard/presentation/widgets/dashboard_header.dart';
import 'package:gtd_mobile_app/features/dashboard/presentation/widgets/dashboard_summary_card.dart';
import 'package:gtd_mobile_app/features/profile/data/repositories/mock_profile_repository.dart';
import 'package:gtd_mobile_app/features/profile/presentation/providers/profile_providers.dart';
import 'package:gtd_mobile_app/features/sync/presentation/widgets/sync_status_banner.dart';
import 'package:gtd_mobile_app/shared/widgets/gtd_error_state.dart';
import 'package:gtd_mobile_app/shared/widgets/gtd_loading.dart';

Widget _wrapWithApp(
  Widget widget, {
  List<Override> overrides = const [],
  ConnectivityStatus initialConnectivity = ConnectivityStatus.online,
}) {
  return ProviderScope(
    overrides: [
      profileRepositoryProvider.overrideWithValue(MockProfileRepository()),
      dashboardRepositoryProvider.overrideWithValue(MockDashboardRepository()),
      assignmentRepositoryProvider.overrideWithValue(
        MockAssignmentRepository(),
      ),
      connectivitySourceProvider.overrideWithValue(
        InMemoryConnectivitySource(initialStatus: initialConnectivity),
      ),
      ...overrides,
    ],
    child: MaterialApp(theme: AppTheme.lightTheme, home: widget),
  );
}

void main() {
  group('DashboardScreen Widget Tests', () {
    testWidgets(
      'Renders streamlined Header, Active Task with progress, 3-column Summary, and Recent Assignments without noisy elements',
      (WidgetTester tester) async {
        await tester.pumpWidget(_wrapWithApp(const DashboardScreen()));

        await tester.pump(const Duration(milliseconds: 650));
        await tester.pumpAndSettle();

        // Header shows real connection pill
        expect(find.text('Online'), findsOneWidget);

        // Redundant / fake elements are removed
        expect(find.text('Shift Aktif'), findsNothing);
        expect(
          find.text('Cari nomor shipment, tongkang, atau tujuan...'),
          findsNothing,
        );

        // Sync banner is hidden when online & synced with zero pending/failed
        expect(find.byType(SyncStatusBanner), findsNothing);

        // Active Task Hero Card shows shipment & stage progress
        expect(find.text('Tugas Aktif'), findsOneWidget);
        expect(find.text('OPS-JKT-09241'), findsOneWidget);
        expect(find.text('1/4 tahap'), findsOneWidget);
        expect(find.text('Buka Detail Shipment'), findsOneWidget);

        // Compact 3-column Operations Summary
        expect(find.text('Ringkasan Kerja'), findsOneWidget);
        final summaryFinder = find.byType(DashboardSummaryCard);
        expect(summaryFinder, findsOneWidget);
        expect(
          find.descendant(of: summaryFinder, matching: find.text('12')),
          findsOneWidget,
        );
        expect(
          find.descendant(of: summaryFinder, matching: find.text('Aktif')),
          findsOneWidget,
        );
        expect(
          find.descendant(of: summaryFinder, matching: find.text('4')),
          findsOneWidget,
        );
        expect(
          find.descendant(of: summaryFinder, matching: find.text('Menunggu')),
          findsOneWidget,
        );
        expect(
          find.descendant(of: summaryFinder, matching: find.text('14')),
          findsOneWidget,
        );
        expect(
          find.descendant(of: summaryFinder, matching: find.text('Selesai')),
          findsOneWidget,
        );

        // Recent Assignments uses bullet format instead of misleading route arrow
        expect(find.text('Penugasan Terbaru'), findsOneWidget);
        expect(find.text('Lihat Semua'), findsOneWidget);
        expect(find.text('Pekanbaru Depot • Dumai Port'), findsOneWidget);
      },
    );

    testWidgets(
      'Keeps primary-colored DashboardHeader fixed while body scrolls',
      (WidgetTester tester) async {
        await tester.pumpWidget(_wrapWithApp(const DashboardScreen()));

        await tester.pump(const Duration(milliseconds: 650));
        await tester.pumpAndSettle();

        final headerFinder = find.byType(DashboardHeader);
        expect(headerFinder, findsOneWidget);

        // Header root Material is transparent so the continuous gradient starts inside it
        final headerMaterial = tester.widget<Material>(
          find
              .descendant(
                of: headerFinder,
                matching: find.byType(Material),
              )
              .first,
        );
        expect(headerMaterial.type, MaterialType.transparency);

        // Header sits outside the scrollable body and stays pinned on scroll
        expect(
          find.descendant(
            of: find.byType(SingleChildScrollView),
            matching: headerFinder,
          ),
          findsNothing,
        );

        // Top gradient fade backdrop starts at y=0 (behind header) and fades cleanly to white
        final fadeFinder = find.byKey(DashboardScreen.fadeBackdropKey);
        expect(fadeFinder, findsOneWidget);
        expect(tester.getTopLeft(fadeFinder).dy, 0.0);
        final fadeDecoratedBox = tester.widget<DecoratedBox>(fadeFinder);
        final fadeDecoration = fadeDecoratedBox.decoration as BoxDecoration;
        final fadeGradient = fadeDecoration.gradient as LinearGradient;
        expect(fadeGradient.colors.first, AppColors.primary);
        expect(fadeGradient.colors.last, AppColors.surface);

        final initialTopLeft = tester.getTopLeft(headerFinder);
        await tester.drag(
          find.byType(SingleChildScrollView),
          const Offset(0, -300),
        );
        await tester.pumpAndSettle();

        expect(tester.getTopLeft(headerFinder), initialTopLeft);
      },
    );

    testWidgets(
      'Shows Offline pill on header when offline and never renders SyncStatusBanner',
      (WidgetTester tester) async {
        await tester.pumpWidget(
          _wrapWithApp(
            const DashboardScreen(),
            initialConnectivity: ConnectivityStatus.offline,
          ),
        );

        await tester.pump(const Duration(milliseconds: 650));
        await tester.pumpAndSettle();

        expect(find.byType(SyncStatusBanner), findsNothing);
        expect(find.text('Offline'), findsOneWidget);
      },
    );

    testWidgets(
      'Renders empty active task fallback when no active assignment exists',
      (WidgetTester tester) async {
        await tester.pumpWidget(
          _wrapWithApp(
            const DashboardScreen(),
            overrides: [
              assignmentRepositoryProvider.overrideWithValue(
                MockAssignmentRepository(shouldReturnEmptyList: true),
              ),
            ],
          ),
        );

        await tester.pump(const Duration(milliseconds: 650));
        await tester.pumpAndSettle();

        expect(find.text('Siap Beroperasi'), findsOneWidget);
        expect(find.text('Lihat Daftar Tugas'), findsOneWidget);
      },
    );

    testWidgets('Renders loading indicator during async metrics fetch', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(_wrapWithApp(const DashboardScreen()));

      expect(find.byType(GtdLoading), findsAtLeast(1));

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

        expect(find.byType(GtdErrorState), findsAtLeast(1));
        expect(find.text(ErrorConstants.unknownTitle), findsAtLeast(1));

        await tester.tap(find.text('Try Again').first, warnIfMissed: false);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 650));
        await tester.pumpAndSettle();

        expect(find.byType(GtdErrorState), findsAtLeast(1));
      },
    );
  });
}
