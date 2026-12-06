@Tags(['live_e2e'])
library;

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gtd_mobile_app/core/database/app_database.dart';
import 'package:gtd_mobile_app/core/network/api_client.dart';
import 'package:gtd_mobile_app/features/assignments/data/repositories/offline_assignment_repository.dart';
import 'package:gtd_mobile_app/features/auth/data/datasources/secure_token_storage.dart';
import 'package:gtd_mobile_app/features/auth/data/repositories/offline_auth_repository.dart';

void main() {
  group('Phase 5L.3 — Real Live Laravel Backend Assignment Pull Test', () {
    test(
      'Authenticates against live Laravel at 8080, pulls real sessions and checkpoints into Drift, verifies local offline read',
      () async {
        // 1. Live ApiClient targeting real Docker backend on 8080
        final liveApiClient = ApiClient(
          baseUrl: const String.fromEnvironment(
            'LIVE_API_BASE_URL',
            defaultValue: 'http://127.0.0.1:8080/api/v1',
          ),
        );
        final secureStorage = InMemorySecureTokenStorage();
        final authRepo = OfflineAuthRepository(
          apiClient: liveApiClient,
          storage: secureStorage,
        );

        // 2. Perform live login using seeded test credentials
        final session = await authRepo.login(
          'fieldworker@lms.local',
          'Admin@1234',
        );

        expect(session.token, isNotEmpty);
        expect(session.user.email, equals('fieldworker@lms.local'));
        expect(liveApiClient.authToken, isNotNull);

        // 3. Isolated in-memory Drift database
        final db = AppDatabase(
          NativeDatabase.memory(
            setup: (raw) => raw.execute('PRAGMA foreign_keys = ON;'),
          ),
        );
        addTearDown(db.close);

        final assignmentRepo = OfflineAssignmentRepository(
          db,
          apiClient: liveApiClient,
        );

        // 4. Execute live pull from real backend
        await assignmentRepo.refreshAssignments();

        // 5. Verify sessions were persisted into Drift
        final storedSessions = await db.shippingSessionsDao.getAllSessions();
        expect(storedSessions, isNotEmpty);

        final trk001 = storedSessions.firstWhere(
          (s) => s.assignmentNo == 'TRK-2024-001',
        );
        expect(trk001.cargoName, contains('Excavator'));
        expect(trk001.unit, equals('Unit'));

        // 6. Verify checkpoints were persisted into Drift
        final checkpoints = await db.sessionCheckpointsDao
            .getCheckpointsForSession(trk001.id);
        expect(checkpoints, isNotEmpty);
        expect(checkpoints.any((c) => c.name == 'Kapal'), isTrue);
        expect(checkpoints.any((c) => c.name == 'Tongkang'), isTrue);

        // 7. Verify domain mapping via getAssignments()
        final assignments = await assignmentRepo.getAssignments();
        expect(assignments, isNotEmpty);
        final liveAssignment = assignments.firstWhere(
          (a) => a.assignmentNumber == 'TRK-2024-001',
        );
        expect(liveAssignment.activities, isNotEmpty);

        // 8. Verify offline access: create repo with NO ApiClient (offline simulation)
        final offlineRepo = OfflineAssignmentRepository(db, apiClient: null);
        final offlineAssignments = await offlineRepo.getAssignments();
        expect(offlineAssignments.length, equals(assignments.length));
        expect(
          offlineAssignments.any((a) => a.assignmentNumber == 'TRK-2024-001'),
          isTrue,
        );
      },
    );
  });
}
