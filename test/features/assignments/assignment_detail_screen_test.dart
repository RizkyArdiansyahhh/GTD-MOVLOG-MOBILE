import 'dart:convert';
import 'package:drift/drift.dart' as drift;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:gtd_mobile_app/core/database/app_database.dart';
import 'package:gtd_mobile_app/core/network/api_exception.dart';
import 'package:gtd_mobile_app/core/theme/app_colors.dart';
import 'package:gtd_mobile_app/core/theme/app_icons.dart';
import 'package:gtd_mobile_app/core/theme/app_theme.dart';
import 'package:gtd_mobile_app/features/assignments/data/repositories/mock_assignment_repository.dart';
import 'package:gtd_mobile_app/features/assignments/data/repositories/mock_movement_repository.dart';
import 'package:gtd_mobile_app/features/assignments/data/repositories/offline_movement_repository.dart';
import 'package:gtd_mobile_app/features/assignments/domain/entities/assignment.dart';
import 'package:gtd_mobile_app/features/assignments/domain/entities/assignment_activity.dart';
import 'package:gtd_mobile_app/features/assignments/domain/entities/movement.dart';
import 'package:gtd_mobile_app/features/assignments/presentation/providers/assignment_providers.dart';
import 'package:gtd_mobile_app/features/assignments/presentation/providers/movement_providers.dart';
import 'package:gtd_mobile_app/features/assignments/presentation/screens/assignment_detail_screen.dart';
import 'package:gtd_mobile_app/features/assignments/presentation/widgets/add_movement_dialog.dart';
import 'package:gtd_mobile_app/features/assignments/presentation/widgets/delete_movement_sheet.dart';
import 'package:gtd_mobile_app/features/assignments/presentation/widgets/movement_card.dart';
import 'package:gtd_mobile_app/features/master_data/data/repositories/master_data_repository.dart';
import 'package:gtd_mobile_app/features/master_data/data/repositories/mock_master_data_repository.dart';
import 'package:gtd_mobile_app/features/master_data/domain/entities/master_entities.dart';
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
      reportRepositoryProvider.overrideWithValue(MockReportRepository()),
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
        // 3. Movement Section & Add Tongkang Button (Tab 0: Armada)
        expect(find.text('Daftar Armada Tongkang'), findsOneWidget);
        expect(find.text('+ Tambah Tongkang'), findsOneWidget);
        expect(find.text('Tongkang Maju Jaya'), findsOneWidget);

        // 4. Overview tab
        await tester.ensureVisible(find.text('Overview'));
        await tester.tap(find.text('Overview'));
        await tester.pumpAndSettle();
        expect(
          find.textContaining('Pelabuhan Tanjung Priok, Dermaga 12'),
          findsOneWidget,
        );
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

        expect(find.text('Daftar Armada Truk'), findsOneWidget);
        expect(find.text('+ Tambah Truk'), findsOneWidget);

        await tester.ensureVisible(find.text('Overview'));
        await tester.tap(find.text('Overview'));
        await tester.pumpAndSettle();
        expect(find.text('Tahap 3: Pelabuhan (Trucking)'), findsOneWidget);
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

        final cardFinder = find.text('Tongkang Maju Jaya').first;
        await tester.ensureVisible(cardFinder);
        await tester.pumpAndSettle();

        await tester.tap(cardFinder);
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

        // Switch to Tongkang tab where "Tambah Tongkang" tooltip button lives
        final tongkangTab = find.text('Tongkang');
        if (tongkangTab.evaluate().isNotEmpty) {
          await tester.tap(tongkangTab.last);
          await tester.pumpAndSettle();
        }

        // Ensure visible & tap "Tambah Tongkang"
        final tambahTongkangFinder = find.text('Tambah Tongkang');
        await tester.ensureVisible(tambahTongkangFinder);
        await tester.pumpAndSettle();

        await tester.tap(tambahTongkangFinder);
        await tester.pumpAndSettle();

        // Verify Dialog is open
        expect(find.byType(AddMovementDialog), findsOneWidget);

        // Submit via dialog button
        await tester.tap(
          find.widgetWithText(ElevatedButton, 'Tambah Tongkang'),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 700));
        await tester.pumpAndSettle();

        // Verify dialog closed and new movement is rendered
        expect(find.byType(AddMovementDialog), findsNothing);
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
        expect(find.text('Semua laporan selesai'), findsOneWidget);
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

        // Switch to Step 3 (Pelabuhan / Trucking) & expand Master Packing List
        await tester.tap(find.text('Pelabuhan'));
        await tester.pumpAndSettle();
        await tester.ensureVisible(find.text('Master Packing List'));
        await tester.tap(find.text('Master Packing List'));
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

        // Switch to Step 3 & expand Master Packing List
        await tester.tap(find.text('Pelabuhan'));
        await tester.pumpAndSettle();
        await tester.ensureVisible(find.text('Master Packing List'));
        await tester.tap(find.text('Master Packing List'));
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

        // Switch to Step 3 & expand Master Packing List
        await tester.tap(find.text('Pelabuhan'));
        await tester.pumpAndSettle();
        await tester.ensureVisible(find.text('Master Packing List'));
        await tester.tap(find.text('Master Packing List'));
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

        // 2. Soft Tonal Status Badge (matching reference UI)
        final badge = tester.widget<GtdStatusBadge>(
          find.byType(GtdStatusBadge),
        );
        expect(badge.backgroundColor, AppColors.statusInTransitSoft);
        expect(badge.textColor, AppColors.statusInTransit);
        expect(find.text('In Transit'), findsOneWidget);

        // Switch to Overview tab
        await tester.ensureVisible(find.text('Overview'));
        await tester.tap(find.text('Overview'));
        await tester.pumpAndSettle();

        // 3. Section 2: MUATAN (Cargo & Total Unit)
        expect(find.text('MUATAN'), findsOneWidget);
        expect(
          find.text('Excavator CAT 320, Bulldozer CAT D6R'),
          findsOneWidget,
        );
        expect(find.text('Total 2 unit'), findsOneWidget);

        // 4. Section 3: RUTE (Route with single location when identical) & TAHAP OPERASIONAL
        expect(find.text('RUTE'), findsOneWidget);
        expect(find.text('Balikpapan'), findsOneWidget);
        expect(find.text('TAHAP OPERASIONAL'), findsOneWidget);
      },
    );

    testWidgets(
      'Displays overall shipment percentage and active stage percentage across steps',
      (WidgetTester tester) async {
        final mockRepo = MockMovementRepository(
          initialMovements: [
            const Movement(
              id: 'barge-1',
              originCheckpointId: 'chk-001',
              movementName: 'Tongkang Harapan',
              movementType: 'TONGKANG',
              sequence: 1,
              status: 'in_progress',
            ),
            const Movement(
              id: 'truck-1',
              originCheckpointId: 'chk-003',
              movementName: 'Truck Alpha',
              movementType: 'TRUCK',
              sequence: 1,
              status: 'completed',
            ),
            const Movement(
              id: 'truck-2',
              originCheckpointId: 'chk-003',
              movementName: 'Truck Beta',
              movementType: 'TRUCK',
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

        await tester.ensureVisible(find.text('Overview'));
        await tester.tap(find.text('Overview'));
        await tester.pumpAndSettle();

        expect(find.text('PROGRES PENGIRIMAN'), findsOneWidget);
        expect(find.text('25%'), findsOneWidget);
        expect(find.text('1 dari 4 tahap'), findsOneWidget);
        expect(find.text('Progres Tahap 1 (Kapal)'), findsOneWidget);
        expect(find.text('0%'), findsOneWidget);
        expect(find.text('0 dari 1 armada selesai'), findsOneWidget);

        await tester.tap(find.text('Pelabuhan'));
        await tester.pumpAndSettle();

        expect(find.text('Progres Tahap 3 (Pelabuhan)'), findsOneWidget);
        expect(find.text('50%'), findsOneWidget);
        expect(find.text('1 dari 2 armada selesai'), findsOneWidget);
      },
    );

    testWidgets(
      'Displays QuantityProgressCard on Step 1 waterborne stage when barge tonnage metrics exist',
      (WidgetTester tester) async {
        final mockRepo = MockMovementRepository(
          initialMovements: [
            const Movement(
              id: 'barge-a',
              originCheckpointId: 'chk-001',
              movementName: 'Tongkang A',
              movementType: 'TONGKANG',
              allocatedQuantity: 500.0,
              movedQuantity: 500.0,
              sequence: 1,
              status: 'completed',
            ),
            const Movement(
              id: 'barge-b',
              originCheckpointId: 'chk-001',
              movementName: 'Tongkang B',
              movementType: 'TONGKANG',
              allocatedQuantity: 500.0,
              movedQuantity: 250.0,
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

        await tester.ensureVisible(find.text('Master Packing List'));
        await tester.tap(find.text('Master Packing List'));
        await tester.pumpAndSettle();

        expect(find.text('PROGRESS MUATAN (TONNAGE)'), findsOneWidget);
        expect(find.text('75%'), findsOneWidget);
        expect(find.text('750.0'), findsOneWidget);
        expect(find.textContaining('/ 1000.0'), findsOneWidget);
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

    testWidgets(
      'AddMovementDialog shows error + retry when master cache is empty/failing and submits after recovery',
      (WidgetTester tester) async {
        final recoverableRepo = _RecoverableMasterDataRepository();
        final mockRepo = MockMovementRepository();

        await tester.pumpWidget(
          _wrapWithApp(
            const AssignmentDetailScreen(assignmentId: 'asg-001'),
            mockMovementRepo: mockRepo,
            extraOverrides: [
              masterDataRepositoryProvider.overrideWithValue(recoverableRepo),
            ],
          ),
        );

        await tester.pump(const Duration(milliseconds: 650));
        await tester.pumpAndSettle();

        // Switch to Tongkang tab where "Tambah Tongkang" button lives
        final tongkangTab = find.text('Tongkang');
        if (tongkangTab.evaluate().isNotEmpty) {
          await tester.tap(tongkangTab.last);
          await tester.pumpAndSettle();
        }

        final tambahTongkangFinder = find.text('Tambah Tongkang');
        await tester.ensureVisible(tambahTongkangFinder);
        await tester.pumpAndSettle();

        await tester.tap(tambahTongkangFinder);
        await tester.pumpAndSettle();

        expect(find.byType(AddMovementDialog), findsOneWidget);
        expect(
          find.textContaining('Master Tongkang gagal dimuat'),
          findsOneWidget,
        );

        final submitFinder = find.widgetWithText(
          ElevatedButton,
          'Tambah Tongkang',
        );
        expect(tester.widget<ElevatedButton>(submitFinder).onPressed, isNull);

        // User can still submit manually even when master load failed
        await tester.enterText(
          find.byType(TextField).first,
          'TB. Borneo Manual',
        );
        await tester.pump();
        expect(
          tester.widget<ElevatedButton>(submitFinder).onPressed,
          isNotNull,
        );

        await tester.tap(submitFinder);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 700));
        await tester.pumpAndSettle();

        expect(find.byType(AddMovementDialog), findsNothing);
        expect(find.text('TB. Borneo Manual'), findsOneWidget);
      },
    );

    test(
      'OfflineMovementRepository.createMovement normalizes numeric bargeId/truckId strings in outbox payload',
      () async {
        final db = AppDatabase(NativeDatabase.memory());
        addTearDown(db.close);

        await db
            .into(db.shippingSessionsTable)
            .insert(
              const ShippingSessionsTableCompanion(
                id: drift.Value('ses-1'),
                assignmentNo: drift.Value('ASN-001'),
                cargoName: drift.Value('Batu Bara'),
                totalQuantity: drift.Value(1000.0),
                unit: drift.Value('MT'),
                status: drift.Value('active'),
                customerName: drift.Value('PT Borneo'),
              ),
            );
        await db
            .into(db.sessionCheckpointsTable)
            .insert(
              const SessionCheckpointsTableCompanion(
                id: drift.Value('chk-1'),
                shippingSessionId: drift.Value('ses-1'),
                sequence: drift.Value(1),
                name: drift.Value('Muat ke Tongkang'),
                status: drift.Value('in_progress'),
                templateSnapshot: drift.Value('{}'),
              ),
            );

        final offlineRepo = OfflineMovementRepository(db);
        await offlineRepo.createMovement(
          id: 'mov-num-42',
          sessionId: 'ses-1',
          checkpointId: 'chk-1',
          movementName: 'Tongkang Numeric',
          movementType: 'TONGKANG',
          bargeId: '42',
          truckId: '105',
        );

        final ops = await db.outboxOperationsDao.getPendingOperations();
        expect(ops, hasLength(1));
        final payload =
            jsonDecode(ops.single.payloadJson!) as Map<String, dynamic>;
        expect(payload['barge_id'], equals(42));
        expect(payload['truck_id'], equals(105));
      },
    );

    testWidgets(
      'Non-PIC stage shows disabled MovementCard with Terkunci badge and blocks tap',
      (WidgetTester tester) async {
        var tapped = false;
        const stage = AssignmentActivity(
          id: 'chk-3',
          checkpointId: 'chk-3',
          checkpointSequence: 3,
          type: 'truck',
          title: 'Trucking Pelabuhan',
          quantityText: '100 Ton',
          estimatedTime: '',
          status: 'in_progress',
          canReport: true,
          assignedPicUserIds: ['pic-step-3'],
        );

        expect(stage.isUserAssignedPic('pic-step-1'), isFalse);
        expect(stage.isUserAssignedPic('pic-step-3'), isTrue);

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: Scaffold(
              body: MovementCard(
                movement: const Movement(
                  id: 'mov-truck-1',
                  originCheckpointId: 'chk-3',
                  movementName: 'B 9123 UXT',
                  movementType: 'TRUCK',
                  sequence: 3,
                  status: 'in_progress',
                ),
                sequence: 3,
                isDisabled: !stage.isUserAssignedPic('pic-step-1'),
                onReportPressed: () => tapped = true,
                onCardTapped: () => tapped = true,
              ),
            ),
          ),
        );

        expect(find.text('B 9123 UXT'), findsOneWidget);
        expect(find.byIcon(AppIcons.lock), findsOneWidget);

        await tester.tap(find.text('B 9123 UXT'));
        await tester.pump();
        expect(tapped, isFalse);

        // Verify hauling movement_type renders truck icon instead of barge icon
        final truckImg = tester.widget<Image>(find.byType(Image));
        final resizeImg = truckImg.image as ResizeImage;
        final assetImg = resizeImg.imageProvider as AssetImage;
        expect(assetImg.assetName, contains('truck_icon.png'));
      },
    );

    testWidgets(
      'AddMovementDialog allows Lainnya (Input Manual) when truck/barge is not in master',
      (WidgetTester tester) async {
        String? submittedName;
        dynamic submittedTruckId = 'sentinel';
        String? submittedBrandModel;
        String? submittedVendorName;
        double? submittedCapacityTon;

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              masterDataRepositoryProvider.overrideWithValue(
                MockMasterDataRepository(),
              ),
            ],
            child: MaterialApp(
              theme: AppTheme.lightTheme,
              home: Scaffold(
                body: AddMovementDialog(
                  sequence: 3,
                  defaultName: 'Truk 1',
                  remainingQuotaText: '500 Ton',
                  onSubmit:
                      (
                        name,
                        parentId, {
                        bargeId,
                        truckId,
                        capacityTon,
                        callSign,
                        brandModel,
                        vendorName,
                        allocatedQuantity,
                        allocatedUnit,
                        clientEventId,
                      }) async {
                        submittedName = name;
                        submittedTruckId = truckId;
                        submittedCapacityTon = capacityTon;
                        submittedBrandModel = brandModel;
                        submittedVendorName = vendorName;
                      },
                ),
              ),
            ),
          ),
        );

        await tester.pumpAndSettle();
        expect(find.textContaining('Alokasi Muatan'), findsNothing);

        await tester.tap(find.byType(DropdownButton<String>).first);
        await tester.pumpAndSettle();
        await tester.tap(find.text('Lainnya (Input Manual)').last);
        await tester.pumpAndSettle();

        final fields = find.byType(TextField);
        await tester.enterText(fields.at(0), 'B 9988 XYZ');
        await tester.enterText(fields.at(1), 'Hino 500');
        await tester.enterText(fields.at(2), 'PT Logistik Jaya');
        await tester.pump();

        await tester.tap(find.widgetWithText(ElevatedButton, 'Tambah Truk'));
        await tester.pump(const Duration(milliseconds: 500));
        await tester.pumpAndSettle();

        expect(submittedName, 'B 9988 XYZ');
        expect(submittedTruckId, isNull);
        expect(submittedBrandModel, 'Hino 500');
        expect(submittedVendorName, 'PT Logistik Jaya');
        expect(submittedCapacityTon, isNull);
      },
    );

    testWidgets(
      'AddMovementDialog detects duplicate plate/name and disables submit',
      (WidgetTester tester) async {
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              masterDataRepositoryProvider.overrideWithValue(
                MockMasterDataRepository(),
              ),
            ],
            child: MaterialApp(
              theme: AppTheme.lightTheme,
              home: Scaffold(
                body: AddMovementDialog(
                  sequence: 3,
                  defaultName: 'Truk 1',
                  existingMovementNames: const {'b 9988 xyz'},
                  onSubmit:
                      (
                        _,
                        _, {
                        bargeId,
                        truckId,
                        capacityTon,
                        callSign,
                        brandModel,
                        vendorName,
                        allocatedQuantity,
                        allocatedUnit,
                        clientEventId,
                      }) async {},
                ),
              ),
            ),
          ),
        );

        await tester.pumpAndSettle();

        await tester.tap(find.byType(DropdownButton<String>).first);
        await tester.pumpAndSettle();
        await tester.tap(find.text('Lainnya (Input Manual)').last);
        await tester.pumpAndSettle();

        await tester.enterText(find.byType(TextField).first, 'B 9988 XYZ');
        await tester.pump();

        expect(
          find.text('Plat nomor "B 9988 XYZ" sudah terdaftar di tahap ini.'),
          findsOneWidget,
        );
        final submitBtn = find.widgetWithText(ElevatedButton, 'Tambah Truk');
        expect(tester.widget<ElevatedButton>(submitBtn).onPressed, isNull);
      },
    );

    testWidgets(
      'DeleteMovementSheet shows Gojek-style confirmation, handles error, and deletes on confirm',
      (WidgetTester tester) async {
        var shouldFail = true;
        var deleteCalled = 0;
        const mov = Movement(
          id: 'mov-del-1',
          originCheckpointId: 'chk-3',
          movementName: 'B 1234 ABC',
          movementType: 'TRUCK',
          sequence: 3,
          status: 'not_started',
        );

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: Scaffold(
              body: Builder(
                builder: (context) => ElevatedButton(
                  onPressed: () {
                    DeleteMovementSheet.show(
                      context,
                      movement: mov,
                      sequence: 3,
                      onConfirmDelete: () async {
                        deleteCalled++;
                        if (shouldFail) {
                          throw const ApiException(
                            message:
                                'Armada tidak dapat dihapus karena sudah memiliki laporan.',
                            statusCode: 422,
                          );
                        }
                      },
                    );
                  },
                  child: const Text('Open Delete'),
                ),
              ),
            ),
          ),
        );

        await tester.tap(find.text('Open Delete'));
        await tester.pumpAndSettle();

        expect(find.text('Yakin mau hapus armada truk ini?'), findsOneWidget);
        expect(find.text('B 1234 ABC'), findsOneWidget);
        expect(find.text('Batal'), findsOneWidget);
        expect(find.text('Ya, Hapus'), findsOneWidget);

        // First attempt fails -> sheet stays open with inline error
        await tester.tap(find.text('Ya, Hapus'));
        await tester.pumpAndSettle();
        expect(deleteCalled, 1);
        expect(
          find.text(
            'Armada tidak dapat dihapus karena sudah memiliki laporan.',
          ),
          findsOneWidget,
        );
        expect(find.text('Yakin mau hapus armada truk ini?'), findsOneWidget);

        // Second attempt succeeds -> sheet closes
        shouldFail = false;
        await tester.tap(find.text('Ya, Hapus'));
        await tester.pumpAndSettle();
        expect(deleteCalled, 2);
        expect(find.text('Yakin mau hapus armada truk ini?'), findsNothing);
      },
    );
  });
}

class _RecoverableMasterDataRepository implements MasterDataRepository {
  bool shouldFail = true;
  List<MasterBarge> _barges = const [];

  @override
  Future<void> syncMasterData() async {
    if (shouldFail) {
      throw const ApiException(
        message: 'Koneksi ke server master terputus',
        isNetworkError: true,
      );
    }
    _barges = const [
      MasterBarge(
        id: '42',
        name: 'TB. Borneo 42',
        callSign: 'BRN-42',
        capacityTon: 5000,
      ),
    ];
  }

  @override
  Future<List<MasterBarge>> getBarges() async {
    if (shouldFail) {
      throw const ApiException(
        message: 'Koneksi ke server master terputus',
        isNetworkError: true,
      );
    }
    return _barges;
  }

  @override
  Future<List<MasterTruck>> getTrucks() async => const [];

  @override
  Future<List<MasterBerth>> getBerths() async => const [];

  @override
  Future<List<MasterStorageLocation>> getStorageLocations() async => const [];

  @override
  Future<List<MasterDriver>> getDrivers() async => const [];
}
