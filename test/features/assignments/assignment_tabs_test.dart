import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gtd_mobile_app/features/assignments/domain/entities/assignment.dart';
import 'package:gtd_mobile_app/features/assignments/presentation/providers/assignment_providers.dart';
import 'package:gtd_mobile_app/features/assignments/presentation/screens/assignment_list_screen.dart';
import 'package:gtd_mobile_app/shared/widgets/gtd_bottom_nav_bar.dart';

void main() {
  final sampleAssignments = [
    const Assignment(
      id: 'asg-active',
      assignmentNumber: 'SES-AKTIF-01',
      title: 'Batubara Aktif',
      location: 'Jetty A -> Site B',
      status: 'in_transit',
      activities: [],
    ),
    const Assignment(
      id: 'asg-done',
      assignmentNumber: 'SES-SELESAI-02',
      title: 'Excavator Selesai',
      location: 'Port C -> Site D',
      status: 'completed',
      activities: [],
    ),
  ];

  testWidgets('GtdBottomNavBar renders 4 tabs: Home, Tugas, Riwayat, Profil', (tester) async {
    var tapped = -1;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          bottomNavigationBar: GtdBottomNavBar(
            currentIndex: 1,
            onTap: (i) => tapped = i,
          ),
        ),
      ),
    );

    expect(find.text('Home'), findsOneWidget);
    expect(find.text('Tugas'), findsOneWidget);
    expect(find.text('Riwayat'), findsOneWidget);
    expect(find.text('Profil'), findsOneWidget);

    await tester.tap(find.text('Riwayat'));
    expect(tapped, 2);
  });

  testWidgets('AssignmentListScreen active mode shows only active shipments', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          assignmentListProvider.overrideWith((_) async => sampleAssignments),
        ],
        child: const MaterialApp(
          home: AssignmentListScreen(mode: AssignmentListMode.active),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));

    expect(find.text('Tugas Aktif'), findsOneWidget);
    expect(find.text('1 Aktif'), findsOneWidget);
    expect(find.text('SES-AKTIF-01'), findsOneWidget);
    expect(find.text('SES-SELESAI-02'), findsNothing);
  });

  testWidgets('AssignmentListScreen history mode shows only completed shipments', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          assignmentListProvider.overrideWith((_) async => sampleAssignments),
        ],
        child: const MaterialApp(
          home: AssignmentListScreen(mode: AssignmentListMode.history),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));

    expect(find.text('Riwayat Tugas'), findsOneWidget);
    expect(find.text('1 Selesai'), findsOneWidget);
    expect(find.text('SES-SELESAI-02'), findsOneWidget);
    expect(find.text('SES-AKTIF-01'), findsNothing);
  });
}
