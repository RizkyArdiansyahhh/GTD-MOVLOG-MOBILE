import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gtd_mobile_app/core/theme/app_colors.dart';
import 'package:gtd_mobile_app/core/theme/app_icons.dart';
import 'package:gtd_mobile_app/features/assignments/domain/entities/assignment_activity.dart';
import 'package:gtd_mobile_app/features/assignments/presentation/widgets/assignment_stage_stepper.dart';

void main() {
  group('AssignmentStageStepper Widget Tests', () {
    final sampleStages = [
      const AssignmentActivity(
        id: 'act-1',
        type: 'tongkang',
        title: 'Kapal',
        quantityText: '2 Tongkang',
        estimatedTime: '14:00',
        status: 'completed',
        canReport: false,
        checkpointSequence: 1,
      ),
      const AssignmentActivity(
        id: 'act-2',
        type: 'tongkang',
        title: 'Tongkang',
        quantityText: '2 Tongkang',
        estimatedTime: '16:00',
        status: 'in_progress',
        canReport: true,
        checkpointSequence: 2,
      ),
      const AssignmentActivity(
        id: 'act-3',
        type: 'truck',
        title: 'Pelabuhan',
        quantityText: '3 Truk',
        estimatedTime: '18:00',
        status: 'pending',
        canReport: false,
        checkpointSequence: 3,
      ),
      const AssignmentActivity(
        id: 'act-4',
        type: 'truck',
        title: 'Site',
        quantityText: '3 Truk',
        estimatedTime: '20:00',
        status: 'pending',
        canReport: false,
        checkpointSequence: 4,
      ),
    ];

    testWidgets(
      'Renders 4 checkpoints with concise labels, semantic icons, and correct states',
      (WidgetTester tester) async {
        int selected = 2;

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: AssignmentStageStepper(
                stages: sampleStages,
                selectedSequence: selected,
                onStageSelected: (seq) {
                  selected = seq;
                },
              ),
            ),
          ),
        );

        // 1. Check labels exist
        expect(find.text('Kapal'), findsOneWidget);
        expect(find.text('Tongkang'), findsOneWidget);
        expect(find.text('Pelabuhan'), findsOneWidget);
        expect(find.text('Site'), findsOneWidget);

        expect(find.text('STS'), findsOneWidget);
        expect(find.text('Pelindo'), findsOneWidget);
        expect(find.text('Trucking'), findsOneWidget);
        expect(find.text('POD'), findsOneWidget);

        // 2. Check 4 semantic icons exist
        expect(find.byIcon(AppIcons.ship), findsOneWidget);
        expect(find.byIcon(AppIcons.barge), findsOneWidget);
        expect(find.byIcon(AppIcons.truck), findsOneWidget);
        expect(find.byIcon(AppIcons.location), findsOneWidget);

        // 3. Check circle states by key
        // Stage 1 is completed -> findsOneWidget
        expect(
          find.byKey(const ValueKey('checkpoint_circle_completed')),
          findsOneWidget,
        );
        // Stage 2 is in_progress / active -> findsOneWidget
        expect(
          find.byKey(const ValueKey('checkpoint_circle_active')),
          findsOneWidget,
        );
        // Stages 3 and 4 are upcoming -> findsNWidgets(2)
        expect(
          find.byKey(const ValueKey('checkpoint_circle_upcoming')),
          findsNWidgets(2),
        );

        // 4. Verify tap interaction
        await tester.tap(find.text('Pelabuhan'));
        expect(selected, equals(3));
      },
    );

    testWidgets(
      'Does not contain yellow accents anywhere in the checkpoint indicators or connectors',
      (WidgetTester tester) async {
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: AssignmentStageStepper(
                stages: sampleStages,
                selectedSequence: 2,
                onStageSelected: (_) {},
              ),
            ),
          ),
        );

        // Verify no yellow accents (secondary / pending colors) are used
        final containers = tester.widgetList<Container>(find.byType(Container));
        for (final container in containers) {
          final decoration = container.decoration;
          if (decoration is BoxDecoration) {
            expect(decoration.color != AppColors.secondary, isTrue);
            expect(decoration.color != AppColors.secondaryVariant, isTrue);
            expect(decoration.color != AppColors.statusPending, isTrue);
            final border = decoration.border;
            if (border is Border) {
              expect(border.top.color != AppColors.secondary, isTrue);
              expect(border.top.color != AppColors.statusPending, isTrue);
            }
          }
        }
      },
    );

    testWidgets(
      'Renders without overflow on narrow (320px) and typical (390px, 414px) mobile widths',
      (WidgetTester tester) async {
        const widths = [320.0, 360.0, 390.0, 414.0];

        for (final width in widths) {
          tester.view.physicalSize = Size(width, 800);
          tester.view.devicePixelRatio = 1.0;

          await tester.pumpWidget(
            MaterialApp(
              home: Scaffold(
                body: AssignmentStageStepper(
                  stages: sampleStages,
                  selectedSequence: 1,
                  onStageSelected: (_) {},
                ),
              ),
            ),
          );

          expect(tester.takeException(), isNull);
          expect(find.text('Kapal'), findsOneWidget);
          expect(find.text('Tongkang'), findsOneWidget);
          expect(find.text('Pelabuhan'), findsOneWidget);
          expect(find.text('Site'), findsOneWidget);
        }

        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });
      },
    );
  });
}
