import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gtd_mobile_app/core/theme/app_colors.dart';
import 'package:gtd_mobile_app/core/theme/app_icons.dart';
import 'package:gtd_mobile_app/core/theme/app_theme.dart';
import 'package:gtd_mobile_app/features/assignments/domain/entities/assignment.dart';
import 'package:gtd_mobile_app/features/assignments/domain/entities/assignment_activity.dart';
import 'package:gtd_mobile_app/features/assignments/presentation/widgets/assignment_card.dart';
import 'package:gtd_mobile_app/shared/widgets/gtd_status_badge.dart';

void main() {
  group('AssignmentCard Unit & Presentation Tests', () {
    testWidgets(
      'Renders shipment number, location icon with destination, badge, divider, label, and 4 dots',
      (WidgetTester tester) async {
        bool tapped = false;

        final testAssignment = Assignment(
          id: 'asg-test-1',
          assignmentNumber: 'ASG-20260904-PSDCC5',
          title: 'Excavator CAT 320, Bulldozer CAT D6R',
          location: 'Balikpapan',
          customerName: 'Balikpapan',
          status: 'in_transit',
          cargoName: 'Excavator CAT 320',
          totalQuantity: 2,
          unit: 'Unit',
          activities: const [
            AssignmentActivity(
              id: 'chk-1',
              checkpointSequence: 1,
              type: 'tongkang',
              title: 'Kapal (STS)',
              quantityText: '2 Unit',
              estimatedTime: '',
              status: 'completed',
              canReport: false,
            ),
            AssignmentActivity(
              id: 'chk-2',
              checkpointSequence: 2,
              type: 'tongkang',
              title: 'Pelabuhan Muat',
              quantityText: '2 Unit',
              estimatedTime: '',
              status: 'in_progress',
              canReport: true,
            ),
            AssignmentActivity(
              id: 'chk-3',
              checkpointSequence: 3,
              type: 'truck',
              title: 'Transit',
              quantityText: '2 Unit',
              estimatedTime: '',
              status: 'pending',
              canReport: false,
            ),
            AssignmentActivity(
              id: 'chk-4',
              checkpointSequence: 4,
              type: 'truck',
              title: 'Pabrik',
              quantityText: '2 Unit',
              estimatedTime: '',
              status: 'pending',
              canReport: false,
            ),
          ],
        );

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: Scaffold(
              body: AssignmentCard(
                assignment: testAssignment,
                onTap: () => tapped = true,
              ),
            ),
          ),
        );

        // 1. Shipment number is rendered
        expect(find.text('ASG-20260904-PSDCC5'), findsOneWidget);

        // 2. Location icon and destination are rendered
        expect(find.byIcon(AppIcons.locationOutline), findsOneWidget);
        expect(find.text('Balikpapan'), findsOneWidget);

        // 3. Status badge is rendered with Indonesian label
        expect(find.byType(GtdStatusBadge), findsOneWidget);
        expect(find.text('Dalam perjalanan'), findsOneWidget);

        // 4. Subtle horizontal divider & "Progres pengiriman" label are rendered
        expect(find.byType(Divider), findsOneWidget);
        expect(find.text('Progres pengiriman'), findsOneWidget);

        // 5. Cargo name, quantity details, and linear progress bar are NOT rendered
        expect(find.text('Excavator CAT 320, Bulldozer CAT D6R'), findsNothing);
        expect(find.text('2 Unit'), findsNothing);
        expect(find.byType(LinearProgressIndicator), findsNothing);
        expect(find.byIcon(AppIcons.cargo), findsNothing);

        // 6. 4 Progress dots use 1 unified theme color (AppColors.statusInTransit)
        final dot1 = tester.widget<Container>(
          find.byKey(const ValueKey('checkpoint_dot_1')),
        );
        final dot2 = tester.widget<Container>(
          find.byKey(const ValueKey('checkpoint_dot_2')),
        );
        final dot3 = tester.widget<Container>(
          find.byKey(const ValueKey('checkpoint_dot_3')),
        );
        final dot4 = tester.widget<Container>(
          find.byKey(const ValueKey('checkpoint_dot_4')),
        );

        final box1 = dot1.decoration as BoxDecoration;
        final box2 = dot2.decoration as BoxDecoration;
        final box3 = dot3.decoration as BoxDecoration;
        final box4 = dot4.decoration as BoxDecoration;

        // Dot 1 (completed): solid AppColors.statusInTransit
        expect(box1.color, equals(AppColors.statusInTransit));
        expect(box1.border, isNull);

        // Dot 2 (in_progress / on progress): has border in AppColors.statusInTransit
        expect(box2.border, isNotNull);
        expect(box2.border!.top.color, equals(AppColors.statusInTransit));

        // Dot 3 & 4 (pending): faded single color with alpha
        expect(
          box3.color,
          equals(AppColors.statusInTransit.withValues(alpha: 0.2)),
        );
        expect(
          box4.color,
          equals(AppColors.statusInTransit.withValues(alpha: 0.2)),
        );

        // 7. Tapping card triggers onTap callback
        await tester.tap(find.byType(AssignmentCard));
        expect(tapped, isTrue);
      },
    );

    testWidgets(
      'Renders all green dots and Terkirim label when shipment is delivered/completed',
      (WidgetTester tester) async {
        final allCompletedAssignment = Assignment(
          id: 'asg-test-complete',
          assignmentNumber: 'E2E-LIVE-859875',
          title: 'Generator Turbin 859875',
          location: 'Site Tambang Morowali',
          customerName: 'Site Tambang Morowali',
          status: 'delivered',
          activities: const [
            AssignmentActivity(
              id: 'c1',
              checkpointSequence: 1,
              type: 'tongkang',
              title: 'Step 1',
              quantityText: '',
              estimatedTime: '',
              status: 'completed',
              canReport: false,
            ),
            AssignmentActivity(
              id: 'c2',
              checkpointSequence: 2,
              type: 'tongkang',
              title: 'Step 2',
              quantityText: '',
              estimatedTime: '',
              status: 'completed',
              canReport: false,
            ),
            AssignmentActivity(
              id: 'c3',
              checkpointSequence: 3,
              type: 'truck',
              title: 'Step 3',
              quantityText: '',
              estimatedTime: '',
              status: 'completed',
              canReport: false,
            ),
            AssignmentActivity(
              id: 'c4',
              checkpointSequence: 4,
              type: 'truck',
              title: 'Step 4',
              quantityText: '',
              estimatedTime: '',
              status: 'completed',
              canReport: false,
            ),
          ],
        );

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: Scaffold(
              body: AssignmentCard(assignment: allCompletedAssignment),
            ),
          ),
        );

        expect(find.text('E2E-LIVE-859875'), findsOneWidget);
        expect(find.text('Site Tambang Morowali'), findsOneWidget);
        expect(find.text('Terkirim'), findsOneWidget);

        // All 4 dots are solid AppColors.statusSuccess
        for (int i = 1; i <= 4; i++) {
          final dot = tester.widget<Container>(
            find.byKey(ValueKey('checkpoint_dot_$i')),
          );
          final box = dot.decoration as BoxDecoration;
          expect(box.color, equals(AppColors.statusSuccess));
          expect(box.border, isNull);
        }
      },
    );

    testWidgets('Falls back to location when customerName is null or empty', (
      WidgetTester tester,
    ) async {
      final assignmentWithoutCustomer = Assignment(
        id: 'asg-test-loc',
        assignmentNumber: 'SHP-LOC-001',
        title: 'Title',
        location: 'Dermaga Semayang Balikpapan',
        customerName: null,
        status: 'pending',
        activities: const [],
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: Scaffold(
            body: AssignmentCard(assignment: assignmentWithoutCustomer),
          ),
        ),
      );

      expect(find.text('Dermaga Semayang Balikpapan'), findsOneWidget);
      expect(find.text('Tertunda'), findsOneWidget);

      // When activities are empty, dots use 1 unified pending color
      for (int i = 1; i <= 4; i++) {
        final dot = tester.widget<Container>(
          find.byKey(ValueKey('checkpoint_dot_$i')),
        );
        final box = dot.decoration as BoxDecoration;
        expect(
          box.color,
          equals(AppColors.statusPending.withValues(alpha: 0.2)),
        );
      }
    });
  });
}
