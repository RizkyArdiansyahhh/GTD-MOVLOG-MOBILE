import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gtd_mobile_app/core/theme/app_icons.dart';
import 'package:gtd_mobile_app/core/theme/app_theme.dart';
import 'package:gtd_mobile_app/features/assignments/presentation/screens/movement_detail_screen.dart';
import 'package:gtd_mobile_app/features/auth/domain/entities/auth_user.dart';
import 'package:gtd_mobile_app/features/reports/domain/policies/report_permission_policy.dart';
import 'package:gtd_mobile_app/features/reports/presentation/models/mock_report_task.dart';

void main() {
  group('ReportPermissionPolicy Unit Tests', () {
    const picList = [
      MockPicAssignment(
        userId: 'usr_doc_01',
        name: 'Budi Santoso',
        role: 'Dokumentasi',
        phone: '0812-1111',
        responsibilityScope: 'dokumentasi',
        isPrimary: false,
      ),
      MockPicAssignment(
        userId: 'usr_lead_01',
        name: 'Andi Pratama',
        role: 'Operasional',
        phone: '0812-2222',
        responsibilityScope: 'ALL',
        isPrimary: true,
      ),
      MockPicAssignment(
        userId: 'usr_lash_01',
        name: 'Rudi Wijaya',
        role: 'Lashing',
        phone: '0812-3333',
        responsibilityScope: 'lashing',
        isPrimary: false,
      ),
    ];

    const taskCiqp = MockReportTask(
      code: 'ciqp',
      title: 'CIQP',
      description: 'Pemeriksaan CIQP',
      status: 'not_started',
    );

    const taskLashing = MockReportTask(
      code: 'lashing',
      title: 'Lashing',
      description: 'Lashing muatan',
      status: 'not_started',
    );

    const taskCompleted = MockReportTask(
      code: 'ciqp',
      title: 'CIQP',
      description: 'Pemeriksaan CIQP',
      status: 'completed',
    );

    const userDoc = AuthUser(
      id: 'usr_doc_01',
      name: 'Budi Santoso',
      email: 'budi@example.com',
      roles: ['field-worker'],
      status: 'active',
    );

    const userLash = AuthUser(
      id: 'usr_lash_01',
      name: 'Rudi Wijaya',
      email: 'rudi@example.com',
      roles: ['field-worker'],
      status: 'active',
    );

    const userLead = AuthUser(
      id: 'usr_lead_01',
      name: 'Andi Pratama',
      email: 'andi@example.com',
      roles: ['field-worker'],
      status: 'active',
    );

    const userUnassigned = AuthUser(
      id: 'usr_stranger_99',
      name: 'Orang Luar',
      email: 'stranger@example.com',
      roles: ['field-worker'],
      status: 'active',
    );

    const userAdmin = AuthUser(
      id: 'usr_admin_01',
      name: 'Super Admin',
      email: 'admin@example.com',
      roles: ['admin'],
      status: 'active',
    );

    test(
      'Any assigned PIC (Dokumentasi, Lashing, Lead) can edit all tasks in the assigned step',
      () {
        // PIC Dokumentasi can edit CIQP and Lashing
        expect(
          ReportPermissionPolicy.canEditTask(
            task: taskCiqp,
            currentUser: userDoc,
            picAssignments: picList,
          ),
          isTrue,
        );
        expect(
          ReportPermissionPolicy.canEditTask(
            task: taskLashing,
            currentUser: userDoc,
            picAssignments: picList,
          ),
          isTrue,
        );

        // PIC Lashing can edit Lashing and CIQP
        expect(
          ReportPermissionPolicy.canEditTask(
            task: taskLashing,
            currentUser: userLash,
            picAssignments: picList,
          ),
          isTrue,
        );
        expect(
          ReportPermissionPolicy.canEditTask(
            task: taskCiqp,
            currentUser: userLash,
            picAssignments: picList,
          ),
          isTrue,
        );
      },
    );

    test(
      'Lead PIC (isPrimary or scope ALL) can edit all non-completed tasks',
      () {
        expect(
          ReportPermissionPolicy.canEditTask(
            task: taskCiqp,
            currentUser: userLead,
            picAssignments: picList,
          ),
          isTrue,
        );

        expect(
          ReportPermissionPolicy.canEditTask(
            task: taskLashing,
            currentUser: userLead,
            picAssignments: picList,
          ),
          isTrue,
        );
      },
    );

    test(
      'Admin user cannot edit report tasks without Field Worker PIC assignment',
      () {
        expect(
          ReportPermissionPolicy.canEditTask(
            task: taskCiqp,
            currentUser: userAdmin,
            picAssignments: picList,
          ),
          isFalse,
        );
      },
    );

    test('Unassigned user cannot edit any task', () {
      expect(
        ReportPermissionPolicy.canEditTask(
          task: taskCiqp,
          currentUser: userUnassigned,
          picAssignments: picList,
        ),
        isFalse,
      );

      expect(
        ReportPermissionPolicy.canEditTask(
          task: taskLashing,
          currentUser: userUnassigned,
          picAssignments: picList,
        ),
        isFalse,
      );
    });

    test('Completed tasks are strictly read-only for everyone', () {
      expect(
        ReportPermissionPolicy.canEditTask(
          task: taskCompleted,
          currentUser: userDoc,
          picAssignments: picList,
        ),
        isFalse,
      );

      expect(
        ReportPermissionPolicy.canEditTask(
          task: taskCompleted,
          currentUser: userLead,
          picAssignments: picList,
        ),
        isFalse,
      );

      expect(
        ReportPermissionPolicy.canEditTask(
          task: taskCompleted,
          currentUser: userAdmin,
          picAssignments: picList,
        ),
        isFalse,
      );
    });

    test('isScopeAllowed correctly maps aliases and synonyms', () {
      expect(
        ReportPermissionPolicy.isScopeAllowed('dokumentasi', 'ciqp'),
        isTrue,
      );
      expect(
        ReportPermissionPolicy.isScopeAllowed('dokumentasi', 'dokumen'),
        isTrue,
      );
      expect(
        ReportPermissionPolicy.isScopeAllowed('documentation', 'ciqp'),
        isTrue,
      );
      expect(
        ReportPermissionPolicy.isScopeAllowed('dokumentasi', 'lashing'),
        isFalse,
      );
      expect(
        ReportPermissionPolicy.isScopeAllowed('lashing', 'lashing'),
        isTrue,
      );
      expect(
        ReportPermissionPolicy.isScopeAllowed('lashing', 'quantity'),
        isFalse,
      );
      expect(
        ReportPermissionPolicy.isScopeAllowed('quantity', 'discharge'),
        isTrue,
      );
      expect(
        ReportPermissionPolicy.isScopeAllowed('discharge', 'cargo'),
        isTrue,
      );
      expect(
        ReportPermissionPolicy.isScopeAllowed('operational', 'berthing'),
        isTrue,
      );
      expect(ReportPermissionPolicy.isScopeAllowed('ALL', 'anything'), isTrue);
    });
  });

  group('Role-Based Editing Mobile UI Widget Tests', () {
    const userLash = AuthUser(
      id: 'usr_rudi_01',
      name: 'Rudi Wijaya',
      email: 'rudi@example.com',
      roles: ['field-worker'],
      status: 'active',
    );

    const userUnassigned = AuthUser(
      id: 'usr_stranger_99',
      name: 'Orang Luar',
      email: 'stranger@example.com',
      roles: ['field-worker'],
      status: 'active',
    );

    testWidgets('Assigned PIC sees Lapor for all tasks without lock icons', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: const MovementDetailScreen(
            movementId: 'MV-001',
            movementName: 'TB. Nusantara Jaya',
            movementType: 'TONGKANG',
            sequence: 1,
            currentUser: userLash,
          ),
        ),
      );

      await tester.pumpAndSettle();

      // Granular movement tasks should be rendered (e.g. Lashing, Barge Cast Off)
      expect(find.text('Lashing'), findsWidgets);
      expect(find.text('Barge Cast Off (Lepas Sandar)'), findsWidgets);

      // Lock icons should NOT be present for assigned PIC on any task
      expect(find.byIcon(AppIcons.lock), findsNothing);

      // Action buttons should say Lapor
      expect(find.text('Lapor'), findsWidgets);
    });

    testWidgets(
      'Unassigned worker sees Lihat with Lock for all tasks, opens read-only',
      (WidgetTester tester) async {
        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: const MovementDetailScreen(
              movementId: 'MV-001',
              movementName: 'TB. Nusantara Jaya',
              movementType: 'TONGKANG',
              sequence: 1,
              currentUser: userUnassigned,
            ),
          ),
        );

        await tester.pumpAndSettle();

        // Lock icons should be rendered for all tasks because user is not assigned to this checkpoint
        expect(find.byIcon(AppIcons.lock), findsWidgets);
        expect(find.text('Lihat'), findsWidgets);

        // Tapping Lashing opens ReportTaskFormScreen in read-only mode
        final lashingFinder = find.text('Lashing').first;
        await tester.ensureVisible(lashingFinder);
        await tester.pumpAndSettle();

        await tester.tap(lashingFinder);
        await tester.pumpAndSettle();

        // Inside ReportTaskFormScreen in read-only mode:
        // 1. Lock indicator banner must be displayed
        expect(
          find.text(
            'Hanya PIC yang bertanggung jawab yang dapat mengedit laporan ini',
          ),
          findsOneWidget,
        );

        // 2. Edit action buttons must NOT be displayed
        expect(find.text('Simpan Laporan'), findsNothing);
        expect(find.text('Simpan Draft'), findsNothing);

        // 3. Return button with read-only badge is displayed
        expect(find.text('Kembali (Hanya Lihat)'), findsOneWidget);

        // Tap Kembali
        final kembaliBtn = find.text('Kembali (Hanya Lihat)');
        await tester.ensureVisible(kembaliBtn);
        await tester.pumpAndSettle();
        await tester.tap(kembaliBtn);
        await tester.pumpAndSettle();

        expect(find.text('LAPORAN MOVEMENT'), findsOneWidget);
      },
    );
  });
}
