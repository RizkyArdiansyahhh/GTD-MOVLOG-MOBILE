@Tags(['live_e2e'])
library;

import 'dart:io';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gtd_mobile_app/core/database/app_database.dart';
import 'package:gtd_mobile_app/core/network/api_client.dart';
import 'package:gtd_mobile_app/core/sync/outbox_processor.dart';
import 'package:gtd_mobile_app/core/sync/sync_engine.dart';
import 'package:gtd_mobile_app/features/assignments/data/repositories/offline_assignment_repository.dart';
import 'package:gtd_mobile_app/features/assignments/data/repositories/offline_movement_repository.dart';
import 'package:gtd_mobile_app/features/auth/data/datasources/secure_token_storage.dart';
import 'package:gtd_mobile_app/features/auth/data/repositories/offline_auth_repository.dart';
import 'package:gtd_mobile_app/features/reports/data/repositories/offline_report_repository.dart';

void main() {
  group('Phase 5L.4 — Real Live Backend Movement, Report & Photo Sync E2E', () {
    test(
      'Authenticates against live Laravel at 8080, registers truck movement, saves report draft, uploads photo, and verifies atomic reconciliation in Drift',
      () async {
        // 1. Authenticate with real Laravel Sanctum on Docker port 8080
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

        final authSession = await authRepo.login(
          'fieldworker@lms.local',
          'Admin@1234',
          deviceName: 'live_sync_${DateTime.now().millisecondsSinceEpoch}',
        );
        expect(authSession.token, isNotEmpty);
        expect(liveApiClient.authToken, isNotNull);

        // 2. Set up clean in-memory Drift database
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
        final movementRepo = OfflineMovementRepository(
          db,
          apiClient: liveApiClient,
        );
        final reportRepo = OfflineReportRepository(
          db,
          apiClient: liveApiClient,
        );
        final outboxProcessor = OutboxProcessor(
          db: db,
          apiClient: liveApiClient,
        );
        final syncEngine = SyncEngine(
          db: db,
          outboxProcessor: outboxProcessor,
          apiClient: liveApiClient,
        );
        addTearDown(syncEngine.dispose);

        // 3. Pull live assignments from Laravel into Drift
        await assignmentRepo.refreshAssignments();

        final sessions = await db.shippingSessionsDao.getAllSessions();
        expect(sessions, isNotEmpty);

        final ses2048 = sessions.firstWhere(
          (s) => s.assignmentNo == 'SES-2048',
        );
        await assignmentRepo.refreshAssignmentById(ses2048.id);
        final checkpoints = await db.sessionCheckpointsDao
            .getCheckpointsForSession(ses2048.id);

        // Checkpoint sequence 3 is Pelabuhan (in_progress, PIC: Budi Santoso)
        final pelabuhanChk = checkpoints.firstWhere((c) => c.sequence == 3);
        expect(pelabuhanChk.name, equals('Pelabuhan'));

        // Checkpoint sequence 1 is Kapal (has parent Tongkang)
        final kapalChk = checkpoints.firstWhere((c) => c.sequence == 1);
        final kapalMovements = await db.movementsDao
            .getMovementsByOriginCheckpoint(kapalChk.id);
        expect(kapalMovements, isNotEmpty);
        final parentTongkang = kapalMovements.first;

        // 4. Obtain active master data for Truck and Driver
        final trucksResp = await liveApiClient.get<List<dynamic>>('/master/trucks');
        expect(trucksResp.success, isTrue);
        expect(trucksResp.data, isNotEmpty);
        final truckData = trucksResp.data!.first as Map<String, dynamic>;
        final activeTruckId = truckData['id'];

        final driversResp = await liveApiClient.get<List<dynamic>>('/master/drivers');
        expect(driversResp.success, isTrue);
        expect(driversResp.data, isNotEmpty);
        final driverData = driversResp.data!.first as Map<String, dynamic>;
        final driverId = driverData['id'];

        // 4. Create local Truck movement with unique timestamp in name
        final uniqueId = DateTime.now().millisecondsSinceEpoch % 100000;
        final truckName = 'DT Live Sync $uniqueId';

        final localTruck = await movementRepo.createMovement(
          id: '',
          sessionId: ses2048.id,
          sequence: 3,
          checkpointId: pelabuhanChk.id,
          movementName: truckName,
          movementType: 'TRUCK',
          parentMovementId: parentTongkang.id,
          truckId: activeTruckId,
        );

        expect(localTruck.isPendingSync, isTrue);

        // Retrieve the initialized report for this movement
        final initialReport = await db.reportsDao
            .getReportForCheckpointAndMovement(pelabuhanChk.id, localTruck.id);
        expect(initialReport, isNotNull);

        // 5. Save Report Draft locally
        await reportRepo.saveReportDraft(
          sessionId: ses2048.id,
          checkpointId: pelabuhanChk.id,
          movementId: localTruck.id,
          reportId: initialReport!.id,
          fieldValues: {
            'license_plate': truckData['license_plate']?.toString() ?? 'B 9123 XA',
            'driver_id': driverId.toString(),
          },
          notes: 'Inspeksi fisik live test',
          latitude: -1.269,
          longitude: 116.825,
        );

        final localReport = await db.reportsDao.getReportById(initialReport.id);
        expect(localReport, isNotNull);
        expect(localReport!.isPendingSync, isTrue);

        // 6. Queue photo upload
        final tempDir = Directory.systemTemp.createTempSync('live_photo_');
        final tempPhoto = File('${tempDir.path}/live_depan_$uniqueId.png');
        // Valid 1x1 PNG bytes
        tempPhoto.writeAsBytesSync([
          0x89,
          0x50,
          0x4E,
          0x47,
          0x0D,
          0x0A,
          0x1A,
          0x0A,
          0x00,
          0x00,
          0x00,
          0x0D,
          0x49,
          0x48,
          0x44,
          0x52,
          0x00,
          0x00,
          0x00,
          0x01,
          0x00,
          0x00,
          0x00,
          0x01,
          0x08,
          0x06,
          0x00,
          0x00,
          0x00,
          0x1F,
          0x15,
          0xC4,
          0x89,
          0x00,
          0x00,
          0x00,
          0x0A,
          0x49,
          0x44,
          0x41,
          0x54,
          0x78,
          0x9C,
          0x63,
          0x00,
          0x01,
          0x00,
          0x00,
          0x05,
          0x00,
          0x01,
          0x0D,
          0x0A,
          0x2D,
          0xB4,
          0x00,
          0x00,
          0x00,
          0x00,
          0x49,
          0x45,
          0x4E,
          0x44,
          0xAE,
          0x42,
          0x60,
          0x82,
        ]);

        await reportRepo.savePhotoMetadata(
          sessionId: ses2048.id,
          checkpointId: pelabuhanChk.id,
          movementId: localTruck.id,
          reportId: initialReport.id,
          fieldKey: 'foto_truk_depan',
          localFilePath: tempPhoto.path,
          caption: 'Foto Depan Truk Live Sync $uniqueId',
        );

        final pendingOps = await db.outboxOperationsDao.getPendingOperations();
        expect(pendingOps.length, 3);

        // 7. Run real SyncEngine against live Laravel backend
        final syncResult = await syncEngine.syncNow();

        expect(syncResult.success, isTrue);
        expect(syncResult.successCount, 3);
        expect(syncResult.failedCount, 0);

        // 8. Verify Drift reconciliation
        final syncedTruck = await db.movementsDao.getMovementById(
          localTruck.id,
        );
        expect(syncedTruck!.isPendingSync, isFalse);
        expect(syncedTruck.syncedAt, isNotNull);

        final syncedReport = await db.reportsDao.getReportById(
          initialReport.id,
        );
        expect(syncedReport!.isPendingSync, isFalse);
        expect(syncedReport.syncedAt, isNotNull);

        final syncedPhotos = await db.reportPhotosDao.getPhotosForReport(
          initialReport.id,
        );
        expect(syncedPhotos.length, 1);
        expect(syncedPhotos[0].uploadStatus, equals('synced'));
        expect(syncedPhotos[0].remoteUrl, contains('/storage/reports/photos/'));

        // All outbox operations are completed
        final remainingPending = await db.outboxOperationsDao
            .getPendingOperations();
        expect(remainingPending, isEmpty);

        tempDir.deleteSync(recursive: true);
      },
    );
  });
}
