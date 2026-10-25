import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:gtd_mobile_app/core/theme/app_colors.dart';
import 'package:gtd_mobile_app/core/theme/app_theme.dart';
import 'package:gtd_mobile_app/features/assignments/data/repositories/mock_assignment_repository.dart';
import 'package:gtd_mobile_app/features/assignments/data/repositories/mock_movement_repository.dart';
import 'package:gtd_mobile_app/features/assignments/domain/entities/assignment.dart';
import 'package:gtd_mobile_app/features/assignments/domain/entities/assignment_activity.dart';
import 'package:gtd_mobile_app/features/assignments/domain/entities/movement.dart';
import 'package:gtd_mobile_app/features/assignments/presentation/providers/assignment_providers.dart';
import 'package:gtd_mobile_app/features/assignments/presentation/providers/movement_providers.dart';
import 'package:gtd_mobile_app/features/assignments/presentation/screens/assignment_detail_screen.dart';
import 'package:gtd_mobile_app/features/master_data/data/repositories/mock_master_data_repository.dart';
import 'package:gtd_mobile_app/features/master_data/presentation/providers/master_data_providers.dart';
import 'package:gtd_mobile_app/features/reports/data/repositories/mock_report_repository.dart';
import 'package:gtd_mobile_app/features/reports/presentation/providers/report_providers.dart';
import 'package:gtd_mobile_app/shared/widgets/gtd_loading.dart';
import 'package:gtd_mobile_app/shared/widgets/gtd_status_badge.dart';

Widget _wrapWithApp(
  Widget widget, {
  MockMovementRepository? mockMovementRepo,
  String initialLocation = '/assignments/asg-001',
  List<Override> extraOverrides = const [],
}) {
  final router = GoRouter(
    initialLocation: initialLocation,
    routes: [
      GoRoute(
        path: '/assignments/:assignmentId',
        builder: (context, state) => widget,
      ),
      GoRoute(
        path: '/assignments/:assignmentId/report/:activityId',
        builder: (context, state) =>
            const Scaffold(body: Text('Report Form Target')),
      ),
    ],
  );

  return ProviderScope(
    overrides: [
      assignmentRepositoryProvider.overrideWithValue(
        MockAssignmentRepository(),
      ),
      movementRepositoryProvider.overrideWithValue(
        mockMovementRepo ?? MockMovementRepository(),
      ),
      masterDataRepositoryProvider.overrideWithValue(
        MockMasterDataRepository(),
      ),
      reportRepositoryProvider.overrideWithValue(
        MockReportRepository(),
      ),
      ...extraOverrides,
    ],
    child: MaterialApp.router(theme: AppTheme.lightTheme, routerConfig: router),
  );
}

void main() {
  group('AssignmentDetailScreen Widget Tests', () {
    testWidgets('Renders loading indicator during async fetch', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        _wrapWithApp(const AssignmentDetailScreen(assignmentId: 'asg-001')),
      );

      expect(find.byType(GtdLoading), findsOneWidget);

      await tester.pump(const Duration(milliseconds: 650));
      await tester.pumpAndSettle();

      expect(find.text('OPS-JKT-09241'), findsOneWidget);
    });

    testWidgets(
      'Renders Detail Assignment title, 4-stage stepper, and default report template card',
      (WidgetTester tester) async {
        await tester.pumpWidget(
          _wrapWithApp(const AssignmentDetailScreen(assignmentId: 'asg-001')),
        );

        await tester.pump(const Duration(milliseconds: 650));
        await tester.pumpAndSettle();

        // 1. Header info
        expect(find.text('Detail Shipment'), findsOneWidget);
        expect(find.text('OPS-JKT-09241'), findsOneWidget);
        expect(
          find.textContaining('Pelabuhan Tanjung Priok, Dermaga 12'),
          findsOneWidget,
        );

        // 2. 4-Stage Stepper
        expect(find.text('TAHAP OPERASIONAL'), findsOneWidget);
        expect(find.text('Kapal'), findsOneWidget);
        expect(find.text('Tongkang'), findsOneWidget);
        expect(find.text('Pelabuhan'), findsOneWidget);
        expect(find.text('Site'), findsOneWidget);

        // 3. Movement Section & Add Tongkang Button
        expect(find.text('Daftar Armada Tongkang'), findsOneWidget);
        expect(find.text('+ Tambah Tongkang'), findsOneWidget);
        expect(find.text('Tongkang Maju Jaya'), findsOneWidget);
        expect(find.text('Buka Task Laporan'), findsOneWidget);
      },
    );

    testWidgets(
      'Switching stepper to Step 3 displays Trucking template and Tambah Truk button',
      (WidgetTester tester) async {
        await tester.pumpWidget(
          _wrapWithApp(const AssignmentDetailScreen(assignmentId: 'asg-001')),
        );

        await tester.pump(const Duration(milliseconds: 650));
        await tester.pumpAndSettle();

        // Tap Pelabuhan (Step 3) in stepper
        await tester.tap(find.text('Pelabuhan'));
        await tester.pumpAndSettle();

        expect(find.text('Tahap 3: Pelabuhan (Trucking)'), findsOneWidget);
        expect(find.text('Daftar Armada Truk'), findsOneWidget);
        expect(find.text('+ Tambah Truk'), findsOneWidget);
      },
    );

    testWidgets(
      'Tapping Buka Task Laporan navigates to Movement Detail Screen',
      (WidgetTester tester) async {
        await tester.pumpWidget(
          _wrapWithApp(const AssignmentDetailScreen(assignmentId: 'asg-001')),
        );

        await tester.pump(const Duration(milliseconds: 650));
        await tester.pumpAndSettle();

        final bukaTaskFinder = find.text('Buka Task Laporan').first;
        await tester.ensureVisible(bukaTaskFinder);
        await tester.pumpAndSettle();

        await tester.tap(bukaTaskFinder);
        await tester.pumpAndSettle();

        expect(find.text('LAPORAN MOVEMENT'), findsOneWidget);
      },
    );

    testWidgets(
      'Tapping Tambah Tongkang opens AddMovementDialog and adds new movement',
      (WidgetTester tester) async {
        final mockRepo = MockMovementRepository();
        await tester.pumpWidget(
          _wrapWithApp(
            const AssignmentDetailScreen(assignmentId: 'asg-001'),
            mockMovementRepo: mockRepo,
          ),
        );

        await tester.pump(const Duration(milliseconds: 650));
        await tester.pumpAndSettle();

        // Ensure visible & tap "+ Tambah Tongkang"
        final tambahTongkangFinder = find.text('+ Tambah Tongkang');
        await tester.ensureVisible(tambahTongkangFinder);
        await tester.pumpAndSettle();

        await tester.tap(tambahTongkangFinder);
        await tester.pumpAndSettle();

        // Verify Dialog is open
        expect(find.text('Tambah Tongkang Baru'), findsOneWidget);
        expect(find.text('Tongkang 2'), findsOneWidget);

        // Submit via dialog button
        await tester.tap(find.text('TAMBAH TONGKANG'));
        await tester.pumpAndSettle();

        // Verify dialog closed and new movement is rendered
        expect(find.text('Tambah Tongkang Baru'), findsNothing);
        expect(find.text('Tongkang 2'), findsOneWidget);
      },
    );

    testWidgets(
      'Shows Selesaikan Tahap button when all movements in active stage are completed',
      (WidgetTester tester) async {
        final mockRepo = MockMovementRepository(
          initialMovements: [
            const Movement(
              id: 'mov-completed',
              originCheckpointId: 'chk-001',
              movementName: 'Tongkang Sukses 01',
              movementType: 'TONGKANG',
              sequence: 1,
              status: 'completed',
            ),
          ],
        );

        await tester.pumpWidget(
          _wrapWithApp(
            const AssignmentDetailScreen(assignmentId: 'asg-001'),
            mockMovementRepo: mockRepo,
          ),
        );

        await tester.pump(const Duration(milliseconds: 650));
        await tester.pumpAndSettle();

        expect(find.text('Selesai'), findsAtLeast(1));
        expect(find.text('Lihat Laporan'), findsOneWidget);
        expect(find.text('Selesaikan Tahap Kapal & Lanjut'), findsOneWidget);
      },
    );

    testWidgets(
      'CASE 1: Truck A allocated=10 moved=7, Truck B allocated=10 moved=4 -> allocated=20, actual moved=11',
      (WidgetTester tester) async {
        final mockRepo = MockMovementRepository(
          initialMovements: [
            const Movement(
              id: 'truck-a',
              originCheckpointId: 'chk-003',
              movementName: 'Truck A',
              movementType: 'TRUCK',
              allocatedQuantity: 10.0,
              movedQuantity: 7.0,
              sequence: 1,
              status: 'completed',
            ),
            const Movement(
              id: 'truck-b',
              originCheckpointId: 'chk-003',
              movementName: 'Truck B',
              movementType: 'TRUCK',
              allocatedQuantity: 10.0,
              movedQuantity: 4.0,
              sequence: 2,
              status: 'in_progress',
            ),
          ],
        );

        await tester.pumpWidget(
          _wrapWithApp(
            const AssignmentDetailScreen(assignmentId: 'asg-001'),
            mockMovementRepo: mockRepo,
          ),
        );

        await tester.pump(const Duration(milliseconds: 650));
        await tester.pumpAndSettle();

        // Switch to Step 3 (Pelabuhan / Trucking)
        await tester.tap(find.text('Pelabuhan'));
        await tester.pumpAndSettle();

        // Verify Quantity Progress Card displays actual moved quantity = 11.0, allocated = 20.0
        expect(find.text('11.0'), findsOneWidget);
        expect(find.textContaining('/ 20.0'), findsOneWidget);
        expect(
          find.text('20.0'),
          findsNothing,
        ); // 20.0 must NOT be the reported quantity!
      },
    );

    testWidgets(
      'CASE 2: Truck completed but moved_quantity = 0 -> expected actual moved = 0, NOT allocated quantity',
      (WidgetTester tester) async {
        final mockRepo = MockMovementRepository(
          initialMovements: [
            const Movement(
              id: 'truck-c',
              originCheckpointId: 'chk-003',
              movementName: 'Truck C',
              movementType: 'TRUCK',
              allocatedQuantity: 10.0,
              movedQuantity: 0.0,
              sequence: 1,
              status: 'completed',
            ),
          ],
        );

        await tester.pumpWidget(
          _wrapWithApp(
            const AssignmentDetailScreen(assignmentId: 'asg-001'),
            mockMovementRepo: mockRepo,
          ),
        );

        await tester.pump(const Duration(milliseconds: 650));
        await tester.pumpAndSettle();

        // Switch to Step 3
        await tester.tap(find.text('Pelabuhan'));
        await tester.pumpAndSettle();

        // Actual moved must be 0.0, NOT 10.0
        expect(find.text('0.0'), findsOneWidget);
        expect(find.textContaining('/ 10.0'), findsOneWidget);
      },
    );

    testWidgets(
      'CASE 3: Truck allocated=10 moved=7 but status completed -> expected actual moved = 7',
      (WidgetTester tester) async {
        final mockRepo = MockMovementRepository(
          initialMovements: [
            const Movement(
              id: 'truck-d',
              originCheckpointId: 'chk-003',
              movementName: 'Truck D',
              movementType: 'TRUCK',
              allocatedQuantity: 10.0,
              movedQuantity: 7.0,
              sequence: 1,
              status: 'completed',
            ),
          ],
        );

        await tester.pumpWidget(
          _wrapWithApp(
            const AssignmentDetailScreen(assignmentId: 'asg-001'),
            mockMovementRepo: mockRepo,
          ),
        );

        await tester.pump(const Duration(milliseconds: 650));
        await tester.pumpAndSettle();

        // Switch to Step 3
        await tester.tap(find.text('Pelabuhan'));
        await tester.pumpAndSettle();

        // Actual moved must be 7.0, NOT 10.0
        expect(find.text('7.0'), findsOneWidget);
        expect(find.textContaining('/ 10.0'), findsOneWidget);
      },
    );

    testWidgets(
      'Renders summary card matching screenshot layout with dark navy status badge and inline cargo quantity',
      (WidgetTester tester) async {
        const assignment = Assignment(
          id: 'asg-test-screenshot',
          assignmentNumber: 'ASG-20260904-PSDCC5',
          title: 'Excavator CAT 320, Bulldozer CAT D6R',
          location: 'Balikpapan',
          customerName: 'Balikpapan',
          cargoName: 'Excavator CAT 320, Bulldozer CAT D6R',
          totalQuantity: 2,
          unit: 'Unit',
          status: 'in_transit',
          activities: [
            AssignmentActivity(
              id: 'chk-1',
              checkpointSequence: 1,
              type: 'tongkang',
              title: 'Kapal (STS)',
              quantityText: '2 Unit',
              estimatedTime: '12:00',
              status: 'in_progress',
              canReport: true,
            ),
          ],
        );

        await tester.pumpWidget(
          _wrapWithApp(
            const AssignmentDetailScreen(assignmentId: 'asg-test-screenshot'),
            initialLocation: '/assignments/asg-test-screenshot',
            extraOverrides: [
              assignmentDetailProvider(
                'asg-test-screenshot',
              ).overrideWith((ref) => assignment),
            ],
          ),
        );

        await tester.pumpAndSettle();

        // 1. Shipment ID
        expect(find.text('ASG-20260904-PSDCC5'), findsOneWidget);

        // 2. Dark Navy Status Badge with white text
        final badge = tester.widget<GtdStatusBadge>(
          find.byType(GtdStatusBadge),
        );
        expect(badge.backgroundColor, AppColors.primary);
        expect(badge.textColor, Colors.white);
        expect(find.text('In Transit'), findsOneWidget);

        // 3. Section 2: MUATAN (Cargo & Total Unit)
        expect(find.text('MUATAN'), findsOneWidget);
        expect(
          find.text('Excavator CAT 320, Bulldozer CAT D6R'),
          findsOneWidget,
        );
        expect(find.text('Total 2 unit'), findsOneWidget);

        // 4. Section 3: RUTE (Route with single location when identical)
        expect(find.text('RUTE'), findsOneWidget);
        expect(find.text('Balikpapan'), findsOneWidget);
        expect(find.byIcon(Icons.location_on_outlined), findsOneWidget);
      },
    );
  });

  group('AssignmentDetailScreen - Route and Cargo Formatting', () {
    test('formatEquipmentSummary formats cargo with total quantity inline', () {
      const assignment = Assignment(
        id: 'test-1',
        assignmentNumber: 'ASG-20260904-PSDCC5',
        title: 'Default Operation',
        cargoName: 'Excavator CAT 320, Bulldozer CAT D6R',
        location: 'Balikpapan',
        customerName: 'Balikpapan',
        status: 'in_transit',
        totalQuantity: 2,
        unit: 'Unit',
        activities: [],
      );

      expect(
        AssignmentDetailScreen.formatEquipmentSummary(assignment),
        'Excavator CAT 320, Bulldozer CAT D6R · 2 Unit',
      );
    });

    test('formatEquipmentSummary handles decimal total quantity cleanly', () {
      const assignment = Assignment(
        id: 'test-2',
        assignmentNumber: 'ASG-20260904-PSDCC6',
        title: 'Default Operation',
        cargoName: 'Batubara',
        location: 'Balikpapan',
        status: 'in_transit',
        totalQuantity: 15.5,
        unit: 'Ton',
        activities: [],
      );

      expect(
        AssignmentDetailScreen.formatEquipmentSummary(assignment),
        'Batubara · 15.5 Ton',
      );
    });

    test(
      'formatEquipmentSummary returns cargo name only when totalQuantity is null or zero',
      () {
        const assignmentNull = Assignment(
          id: 'test-3a',
          assignmentNumber: 'ASN-003A',
          title: 'Fallback Title',
          cargoName: 'Excavator CAT 320',
          location: 'Site A',
          status: 'active',
          activities: [],
        );
        const assignmentZero = Assignment(
          id: 'test-3b',
          assignmentNumber: 'ASN-003B',
          title: 'Fallback Title',
          cargoName: 'Excavator CAT 320',
          location: 'Site A',
          status: 'active',
          totalQuantity: 0,
          unit: 'Unit',
          activities: [],
        );

        expect(
          AssignmentDetailScreen.formatEquipmentSummary(assignmentNull),
          'Excavator CAT 320',
        );
        expect(
          AssignmentDetailScreen.formatEquipmentSummary(assignmentZero),
          'Excavator CAT 320',
        );
      },
    );

    test(
      'formatEquipmentSummary falls back to title if cargoName is null or whitespace',
      () {
        const assignment = Assignment(
          id: 'test-4',
          assignmentNumber: 'ASN-004',
          title: 'Bulldozer Operations',
          cargoName: '   ',
          location: 'Site A',
          status: 'active',
          totalQuantity: 1,
          unit: 'Unit',
          activities: [],
        );

        expect(
          AssignmentDetailScreen.formatEquipmentSummary(assignment),
          'Bulldozer Operations · 1 Unit',
        );
      },
    );

    test('formatRoute returns single location if locations are identical', () {
      const assignment = Assignment(
        id: 'test-5',
        assignmentNumber: 'ASN-005',
        title: 'Title',
        location: 'Balikpapan',
        customerName: 'Balikpapan',
        status: 'active',
        activities: [],
      );

      expect(AssignmentDetailScreen.formatRoute(assignment), 'Balikpapan');
    });

    test(
      'formatRoute preserves differing origin and destination with arrow',
      () {
        const assignment = Assignment(
          id: 'test-5b',
          assignmentNumber: 'ASN-005B',
          title: 'Title',
          location: 'Balikpapan',
          origin: 'Balikpapan',
          destination: 'Samarinda',
          status: 'active',
          activities: [],
        );

        expect(
          AssignmentDetailScreen.formatRoute(assignment),
          'Balikpapan → Samarinda',
        );
      },
    );

    test(
      'formatRoute preserves differing location and customerName with arrow',
      () {
        const assignment = Assignment(
          id: 'test-5c',
          assignmentNumber: 'ASN-005C',
          title: 'Title',
          location: 'Balikpapan',
          customerName: 'Samarinda Site',
          status: 'active',
          activities: [],
        );

        expect(
          AssignmentDetailScreen.formatRoute(assignment),
          'Balikpapan → Samarinda Site',
        );
      },
    );

    test('formatCargo returns clean cargo name or falls back to title', () {
      const assignmentWithCargo = Assignment(
        id: 'test-cargo-1',
        assignmentNumber: 'ASG-001',
        title: 'Default Title',
        cargoName: 'Excavator CAT 320, Bulldozer CAT D6R',
        location: 'Balikpapan',
        status: 'active',
        activities: [],
      );
      const assignmentFallback = Assignment(
        id: 'test-cargo-2',
        assignmentNumber: 'ASG-002',
        title: 'Bulldozer Operations',
        cargoName: '   ',
        location: 'Balikpapan',
        status: 'active',
        activities: [],
      );

      expect(
        AssignmentDetailScreen.formatCargo(assignmentWithCargo),
        'Excavator CAT 320, Bulldozer CAT D6R',
      );
      expect(
        AssignmentDetailScreen.formatCargo(assignmentFallback),
        'Bulldozer Operations',
      );
    });

    test('formatTotalUnitSubtitle returns Total quantity unit or null', () {
      const assignmentWithQty = Assignment(
        id: 'test-qty-1',
        assignmentNumber: 'ASG-001',
        title: 'Title',
        location: 'Balikpapan',
        status: 'active',
        totalQuantity: 2,
        unit: 'Unit',
        activities: [],
      );
      const assignmentZero = Assignment(
        id: 'test-qty-2',
        assignmentNumber: 'ASG-002',
        title: 'Title',
        location: 'Balikpapan',
        status: 'active',
        totalQuantity: 0,
        unit: 'Unit',
        activities: [],
      );

      expect(
        AssignmentDetailScreen.formatTotalUnitSubtitle(assignmentWithQty),
        'Total 2 unit',
      );
      expect(
        AssignmentDetailScreen.formatTotalUnitSubtitle(assignmentZero),
        isNull,
      );
    });

    test(
      'formatRoute handles single location when customerName or location is absent',
      () {
        const withCustOnly = Assignment(
          id: 'test-6a',
          assignmentNumber: 'ASN-006A',
          title: 'Title',
          location: '',
          customerName: 'Balikpapan',
          status: 'active',
          activities: [],
        );
        const withLocOnly = Assignment(
          id: 'test-6b',
          assignmentNumber: 'ASN-006B',
          title: 'Title',
          location: 'Samarinda Port',
          customerName: null,
          status: 'active',
          activities: [],
        );

        expect(AssignmentDetailScreen.formatRoute(withCustOnly), 'Balikpapan');
        expect(
          AssignmentDetailScreen.formatRoute(withLocOnly),
          'Samarinda Port',
        );
      },
    );

    test(
      'formatRoute returns fallback string when all location fields are empty',
      () {
        const emptyAssignment = Assignment(
          id: 'test-7',
          assignmentNumber: 'ASN-007',
          title: 'Title',
          location: '  ',
          customerName: '',
          status: 'active',
          activities: [],
        );

        expect(
          AssignmentDetailScreen.formatRoute(emptyAssignment),
          'Lokasi belum ditentukan',
        );
      },
    );
  });
}
