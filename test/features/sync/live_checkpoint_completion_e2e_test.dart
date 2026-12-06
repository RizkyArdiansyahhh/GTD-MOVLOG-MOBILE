@Tags(['live_e2e'])
library;

import 'dart:convert';
import 'dart:io';
import 'package:dio/dio.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gtd_mobile_app/core/database/app_database.dart';
import 'package:gtd_mobile_app/core/network/api_client.dart';
import 'package:gtd_mobile_app/core/network/api_exception.dart';
import 'package:gtd_mobile_app/features/assignments/data/repositories/offline_assignment_repository.dart';
import 'package:gtd_mobile_app/features/auth/data/datasources/secure_token_storage.dart';
import 'package:gtd_mobile_app/features/auth/data/repositories/offline_auth_repository.dart';
import 'package:gtd_mobile_app/features/dashboard/data/repositories/offline_dashboard_repository.dart';

void main() {
  group(
    'Phase 5L.6 — Real Live Backend Checkpoint Completion & Terminal Lifecycle E2E',
    () {
      const liveBaseUrl = String.fromEnvironment(
        'LIVE_API_BASE_URL',
        defaultValue: 'http://127.0.0.1:8080/api/v1',
      );

      late ApiClient liveApiClient;
      late InMemorySecureTokenStorage secureStorage;
      late OfflineAuthRepository authRepo;
      late AppDatabase db;
      late OfflineAssignmentRepository assignmentRepo;
      late OfflineDashboardRepository dashboardRepo;
      late Directory tempDir;

      // Helper to create 1x1 valid PNG
      File createTestPhoto(String name) {
        final file = File('${tempDir.path}/$name.png');
        file.writeAsBytesSync([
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
        return file;
      }

      // Helper to upload photo to live backend
      Future<void> uploadPhoto({
        required String sessionId,
        required String checkpointId,
        required String movementId,
        required String fieldKey,
        required File photoFile,
      }) async {
        final formData = FormData.fromMap({
          'field_key': fieldKey,
          'caption': 'Foto $fieldKey',
          'photo': await MultipartFile.fromFile(
            photoFile.path,
            filename:
                '${fieldKey}_${DateTime.now().millisecondsSinceEpoch}.png',
          ),
        });

        final resp = await liveApiClient.post<Map<String, dynamic>>(
          '/sessions/$sessionId/checkpoints/$checkpointId/movements/$movementId/report/photos',
          data: formData,
        );
        expect(
          resp.success,
          isTrue,
          reason: 'Failed uploading photo $fieldKey: ${resp.message}',
        );
      }

      setUp(() async {
        tempDir = Directory.systemTemp.createTempSync('live_checkpoint_test_');

        liveApiClient = ApiClient(baseUrl: liveBaseUrl);
        secureStorage = InMemorySecureTokenStorage();
        authRepo = OfflineAuthRepository(
          apiClient: liveApiClient,
          storage: secureStorage,
        );

        // Authenticate with real Laravel Sanctum on Docker
        final session = await authRepo.login(
          'fieldworker@lms.local',
          'Admin@1234',
          deviceName:
              'live_checkpoint_${DateTime.now().millisecondsSinceEpoch}',
        );
        expect(session.token, isNotEmpty);
        expect(liveApiClient.authToken, isNotNull);

        db = AppDatabase(
          NativeDatabase.memory(
            setup: (raw) => raw.execute('PRAGMA foreign_keys = ON;'),
          ),
        );

        assignmentRepo = OfflineAssignmentRepository(
          db,
          apiClient: liveApiClient,
        );
        dashboardRepo = OfflineDashboardRepository(
          db: db,
          apiClient: liveApiClient,
          assignmentRepository: assignmentRepo,
        );
      });

      tearDown(() async {
        try {
          tempDir.deleteSync(recursive: true);
        } catch (_) {}
        await db.close();
      });

      test(
        'Complete 4-Step Lifecycle on Real Laravel Backend: Step 1 -> Step 2 -> Step 3 -> Step 4 -> DELIVERED',
        () async {
          final uniqueId = DateTime.now().millisecondsSinceEpoch % 1000000;
          final assignmentNo = 'E2E-LIVE-$uniqueId';

          // ─── 1. DETERMINISTIC TEST DATA SETUP ON REAL BACKEND ─────────────
          // Create a pristine shipping session with all 4 checkpoints assigned to Budi Santoso
          final phpProcess = await Process.start('docker', [
            'exec',
            '-i',
            'lms_app',
            'php',
          ]);

          phpProcess.stdin.write('''
<?php
require __DIR__ . '/vendor/autoload.php';
\$app = require_once __DIR__ . '/bootstrap/app.php';
\$kernel = \$app->make(Illuminate\\Contracts\\Console\\Kernel::class);
\$kernel->bootstrap();

\$customer = App\\Models\\Customer::first();
\$superAdmin = App\\Models\\User::where('email', 'superadmin@lms.local')->first();
\$worker = App\\Models\\User::where('email', 'fieldworker@lms.local')->first();

\$session = App\\Models\\ShippingSession::create([
    'customer_id'    => \$customer->id,
    'created_by'     => \$superAdmin->id,
    'assignment_no'  => '$assignmentNo',
    'cargo_name'     => 'Generator Turbin $uniqueId',
    'total_quantity' => 1.0,
    'unit'           => 'Unit',
    'origin'         => 'Pelabuhan Merak',
    'destination'    => 'Site Tambang Morowali',
    'status'         => App\\Enums\\ShippingSessionStatus::IN_TRANSIT,
]);

app(App\\Services\\SessionCheckpointService::class)->createCheckpointsForSession(\$session, ['pic_user_id' => \$worker->id]);
App\\Models\\SessionCheckpoint::where('shipping_session_id', \$session->id)->update(['pic_user_id' => \$worker->id]);

echo \$session->id;
''');
          await phpProcess.stdin.close();

          final rawStdout =
              (await phpProcess.stdout.transform(utf8.decoder).join()).trim();
          final rawStderr =
              (await phpProcess.stderr.transform(utf8.decoder).join()).trim();
          final exitCode = await phpProcess.exitCode;

          expect(
            exitCode,
            0,
            reason: 'PHP session creation failed: $rawStderr $rawStdout',
          );
          final ulidRegex = RegExp(r'[0-9a-z]{26}', caseSensitive: false);
          final match = ulidRegex.firstMatch(rawStdout);
          expect(
            match,
            isNotNull,
            reason: 'Could not extract valid ULID from php output: $rawStdout',
          );
          final sessionId = match!.group(0)!;
          expect(sessionId, isNotEmpty);

          // ─── 2. FETCH SESSION DETAILS & MAP 4 CHECKPOINTS ──────────────────
          final sessionResp = await liveApiClient.get<Map<String, dynamic>>(
            '/sessions/$sessionId',
          );
          expect(sessionResp.success, isTrue);
          final sessionData = sessionResp.data!;
          expect(sessionData['status'], equals('in_transit'));

          final rawCheckpoints = (sessionData['checkpoints'] as List)
              .cast<Map<String, dynamic>>();
          rawCheckpoints.sort(
            (a, b) => (a['sequence'] as num).compareTo(b['sequence'] as num),
          );

          final chk1 = rawCheckpoints.firstWhere((c) => c['sequence'] == 1);
          final chk2 = rawCheckpoints.firstWhere((c) => c['sequence'] == 2);
          final chk3 = rawCheckpoints.firstWhere((c) => c['sequence'] == 3);
          final chk4 = rawCheckpoints.firstWhere((c) => c['sequence'] == 4);

          final chk1Id = chk1['id'].toString();
          final chk2Id = chk2['id'].toString();
          final chk3Id = chk3['id'].toString();
          final chk4Id = chk4['id'].toString();

          expect(chk1['status'], equals('in_progress'));
          expect(chk2['status'], equals('pending'));
          expect(chk3['status'], equals('pending'));
          expect(chk4['status'], equals('pending'));

          // ─── 2.1 OBTAIN ACTIVE MASTER DATA FROM API ─────────────────────────
          final bargesResp = await liveApiClient.get<List<dynamic>>('/master/barges');
          expect(bargesResp.success, isTrue);
          expect(bargesResp.data, isNotEmpty);
          final bargeId = (bargesResp.data!.first as Map<String, dynamic>)['id'];

          final berthsResp = await liveApiClient.get<List<dynamic>>('/master/berths');
          expect(berthsResp.success, isTrue);
          expect(berthsResp.data, isNotEmpty);
          final berthId = (berthsResp.data!.first as Map<String, dynamic>)['id'];

          final storagesResp = await liveApiClient.get<List<dynamic>>('/master/storage-locations');
          expect(storagesResp.success, isTrue);
          expect(storagesResp.data, isNotEmpty);
          final storageId = (storagesResp.data!.first as Map<String, dynamic>)['id'];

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

          // ─── NEGATIVE ASSERTION 1: COMPLETE CHECKPOINT BEFORE PREVIOUS IS COMPLETED ───
          expect(
            () => liveApiClient.post(
              '/sessions/$sessionId/checkpoints/$chk2Id/complete',
            ),
            throwsA(
              isA<ApiException>().having(
                (e) => e.statusCode,
                'statusCode',
                anyOf(400, 422),
              ),
            ),
            reason:
                'Cannot complete Checkpoint 2 before Checkpoint 1 is completed',
          );

          // ─── NEGATIVE ASSERTION 2: COMPLETE CHECKPOINT WITH ZERO MOVEMENTS ──────────
          expect(
            () => liveApiClient.post(
              '/sessions/$sessionId/checkpoints/$chk1Id/complete',
            ),
            throwsA(
              isA<ApiException>().having(
                (e) => e.statusCode,
                'statusCode',
                anyOf(400, 422),
              ),
            ),
            reason:
                'Cannot complete Checkpoint 1 without registered physical movements',
          );

          // ─── 3. STEP 1: CREATE TONGKANG & COMPLETE CHECKPOINT 1 ────────────
          final tongkangName = 'Tongkang E2E $uniqueId';
          final mov1Resp = await liveApiClient.post<Map<String, dynamic>>(
            '/sessions/$sessionId/checkpoints/$chk1Id/movements',
            data: {
              'barge_id': bargeId,
              'movement_name': tongkangName,
            },
          );
          expect(mov1Resp.success, isTrue);
          final tongkangId = mov1Resp.data!['id'].toString();
          expect(tongkangId, isNotEmpty);

          // Save Step 1 form fields (CIQP CLEARED) first to satisfy ciqp_cleared gate rule
          final rep1SaveResp = await liveApiClient.post<Map<String, dynamic>>(
            '/sessions/$sessionId/checkpoints/$chk1Id/movements/$tongkangId/report',
            data: {
              'latitude': -1.265386,
              'longitude': 116.831200,
              'event_at': DateTime.now().toUtc().toIso8601String(),
              'action_key': 'ciqp',
              'fields': {
                'nama_mv': 'MV Oceanic Pioneer $uniqueId',
                'nama_tongkang': tongkangName,
                'ciqp_status': 'CLEARED',
                'status_ciqp': 'CLEARED',
                'kapasitas_tongkang': 5000,
                'sandar_longside': '2026-09-03 08:00:00',
                'status_bongkar': 'FINISHED',
                'jumlah_dipindah_sesi': 1000,
                'satuan': 'TON',
                'barge_cast_off': '2026-09-03 12:00:00',
              },
            },
          );
          expect(rep1SaveResp.success, isTrue);

          // Upload 4 required photo slots for Step 1
          final step1Photos = [
            'foto_equipment_lct',
            'foto_ciqp_approval',
            'foto_lashing_tongkang',
            'foto_barge_cast_off',
          ];
          for (final slot in step1Photos) {
            final photoFile = createTestPhoto('step1_$slot');
            await uploadPhoto(
              sessionId: sessionId,
              checkpointId: chk1Id,
              movementId: tongkangId,
              fieldKey: slot,
              photoFile: photoFile,
            );
          }

          // Complete Step 1 Report
          final rep1CompResp = await liveApiClient.post<Map<String, dynamic>>(
            '/sessions/$sessionId/checkpoints/$chk1Id/movements/$tongkangId/report/complete',
          );
          expect(rep1CompResp.success, isTrue);
          expect(rep1CompResp.data!['status'], equals('completed'));

          // Complete Step 1 Checkpoint
          final chk1CompResp = await liveApiClient.post<Map<String, dynamic>>(
            '/sessions/$sessionId/checkpoints/$chk1Id/complete',
          );
          expect(chk1CompResp.success, isTrue);
          expect(chk1CompResp.data!['status'], equals('completed'));

          // ─── 4. STEP 2: REUSE EXACT STEP 1 TONGKANG MOVEMENT ──────────────
          final step2MovsResp = await liveApiClient.get<List<dynamic>>(
            '/sessions/$sessionId/checkpoints/$chk2Id/movements',
          );
          expect(step2MovsResp.success, isTrue);
          final step2Movs = step2MovsResp.data!;
          expect(step2Movs.length, equals(1));
          expect(
            step2Movs.first['id'],
            equals(tongkangId),
            reason: 'Step 2 MUST reuse Step 1 Tongkang movement ID',
          );

          // Upload 4 required photo slots for Step 2
          final step2Photos = [
            'foto_crane_sling_prep',
            'foto_berthing_pelindo',
            'foto_discharge_port',
            'foto_cargo_temporary_storage',
          ];
          for (final slot in step2Photos) {
            final photoFile = createTestPhoto('step2_$slot');
            await uploadPhoto(
              sessionId: sessionId,
              checkpointId: chk2Id,
              movementId: tongkangId,
              fieldKey: slot,
              photoFile: photoFile,
            );
          }

          // Save Step 2 report fields & GPS
          final rep2SaveResp = await liveApiClient.post<Map<String, dynamic>>(
            '/sessions/$sessionId/checkpoints/$chk2Id/movements/$tongkangId/report',
            data: {
              'latitude': -1.250000,
              'longitude': 116.820000,
              'event_at': DateTime.now().toUtc().toIso8601String(),
              'fields': {
                'dermaga_pelindo': berthId.toString(),
                'jadwal_sandar_pelindo': '2026-09-04 02:00:00',
                'waktu_sandar': '2026-09-04 03:30:00',
                'jumlah_didischarge_sesi': 500,
                'status_discharge': 'FINISHED',
                'lokasi_storage': storageId.toString(),
              },
            },
          );
          expect(rep2SaveResp.success, isTrue);

          // Complete Step 2 Report
          final rep2CompResp = await liveApiClient.post<Map<String, dynamic>>(
            '/sessions/$sessionId/checkpoints/$chk2Id/movements/$tongkangId/report/complete',
          );
          expect(rep2CompResp.success, isTrue);
          expect(rep2CompResp.data!['status'], equals('completed'));

          // Complete Step 2 Checkpoint
          final chk2CompResp = await liveApiClient.post<Map<String, dynamic>>(
            '/sessions/$sessionId/checkpoints/$chk2Id/complete',
          );
          expect(chk2CompResp.success, isTrue);
          expect(chk2CompResp.data!['status'], equals('completed'));

          // ─── 5. STEP 3: CREATE TRUCK (WITH TONGKANG PARENT) ───────────────
          // Negative test: Truck with invalid parent
          expect(
            () => liveApiClient.post(
              '/sessions/$sessionId/checkpoints/$chk3Id/movements',
              data: {
                'movement_name': 'Truck Invalid',
                'parent_movement_id': 'invalid_parent_id_9999',
              },
            ),
            throwsA(
              isA<ApiException>().having(
                (e) => e.statusCode,
                'statusCode',
                anyOf(400, 422),
              ),
            ),
            reason:
                'Truck without valid Step 1 parent Tongkang must be rejected',
          );

          final truckName = 'Dump Truck DT $uniqueId';
          final mov3Resp = await liveApiClient.post<Map<String, dynamic>>(
            '/sessions/$sessionId/checkpoints/$chk3Id/movements',
            data: {
              'truck_id': activeTruckId,
              'movement_name': truckName,
              'parent_movement_id': tongkangId,
            },
          );
          expect(mov3Resp.success, isTrue);
          final truckId = mov3Resp.data!['id'].toString();
          expect(truckId, isNotEmpty);
          expect(mov3Resp.data!['parent_movement_id'], equals(tongkangId));

          // Upload 7 required photo slots for Step 3
          final step3Photos = [
            'foto_truk_depan',
            'foto_truk_samping',
            'foto_sim_supir',
            'foto_stnk_truk',
            'foto_lashing_truk',
            'foto_truk_berangkat',
            'foto_surat_jalan',
          ];
          for (final slot in step3Photos) {
            final photoFile = createTestPhoto('step3_$slot');
            await uploadPhoto(
              sessionId: sessionId,
              checkpointId: chk3Id,
              movementId: truckId,
              fieldKey: slot,
              photoFile: photoFile,
            );
          }

          // Save Step 3 fields & GPS
          final rep3SaveResp = await liveApiClient.post<Map<String, dynamic>>(
            '/sessions/$sessionId/checkpoints/$chk3Id/movements/$truckId/report',
            data: {
              'latitude': -1.240000,
              'longitude': 116.810000,
              'event_at': DateTime.now().toUtc().toIso8601String(),
              'fields': {
                'license_plate': truckData['license_plate']?.toString() ?? 'B 9123 XA',
                'driver_id': driverId.toString(),
                'driver_name': driverData['name']?.toString() ?? 'Budi',
                'packing_list_item': 'Turbine Casing & Rotor',
                'quantity_moved': 1,
                'truk_berangkat': '2026-09-04 10:00:00',
              },
            },
          );
          expect(rep3SaveResp.success, isTrue);

          // Complete Step 3 Report
          final rep3CompResp = await liveApiClient.post<Map<String, dynamic>>(
            '/sessions/$sessionId/checkpoints/$chk3Id/movements/$truckId/report/complete',
          );
          expect(rep3CompResp.success, isTrue);
          expect(rep3CompResp.data!['status'], equals('completed'));

          // Complete Step 3 Checkpoint
          final chk3CompResp = await liveApiClient.post<Map<String, dynamic>>(
            '/sessions/$sessionId/checkpoints/$chk3Id/complete',
          );
          expect(chk3CompResp.success, isTrue);
          expect(chk3CompResp.data!['status'], equals('completed'));

          // ─── 6. STEP 4: REUSE EXACT STEP 3 TRUCK MOVEMENT ─────────────────
          final step4MovsResp = await liveApiClient.get<List<dynamic>>(
            '/sessions/$sessionId/checkpoints/$chk4Id/movements',
          );
          expect(step4MovsResp.success, isTrue);
          final step4Movs = step4MovsResp.data!;
          expect(step4Movs.length, equals(1));
          expect(
            step4Movs.first['id'],
            equals(truckId),
            reason: 'Step 4 MUST reuse Step 3 Truck movement ID',
          );

          // Upload 1 required photo slot for Step 4
          final photo4File = createTestPhoto('step4_foto_surat_jalan_ttd_cap');
          await uploadPhoto(
            sessionId: sessionId,
            checkpointId: chk4Id,
            movementId: truckId,
            fieldKey: 'foto_surat_jalan_ttd_cap',
            photoFile: photo4File,
          );

          // Save Step 4 fields & GPS
          final rep4SaveResp = await liveApiClient.post<Map<String, dynamic>>(
            '/sessions/$sessionId/checkpoints/$chk4Id/movements/$truckId/report',
            data: {
              'latitude': -1.180000,
              'longitude': 116.750000,
              'event_at': DateTime.now().toUtc().toIso8601String(),
              'fields': {
                'nama_penerima_site': 'Ir. Hendra (Site Manager)',
                'kondisi_barang': 'LENGKAP_DAN_BAIK',
              },
            },
          );
          expect(rep4SaveResp.success, isTrue);

          // Complete Step 4 Report
          final rep4CompResp = await liveApiClient.post<Map<String, dynamic>>(
            '/sessions/$sessionId/checkpoints/$chk4Id/movements/$truckId/report/complete',
          );
          expect(rep4CompResp.success, isTrue);
          expect(rep4CompResp.data!['status'], equals('completed'));

          // Complete Step 4 Checkpoint (FINAL)
          final chk4CompResp = await liveApiClient.post<Map<String, dynamic>>(
            '/sessions/$sessionId/checkpoints/$chk4Id/complete',
          );
          expect(chk4CompResp.success, isTrue);
          expect(chk4CompResp.data!['status'], equals('completed'));

          // ─── 7. TERMINAL LIFECYCLE VERIFICATION ───────────────────────────
          final finalSessionResp = await liveApiClient
              .get<Map<String, dynamic>>('/sessions/$sessionId');
          expect(finalSessionResp.success, isTrue);
          final finalData = finalSessionResp.data!;

          // Check all 4 checkpoints are completed
          final finalCheckpoints = (finalData['checkpoints'] as List)
              .cast<Map<String, dynamic>>();
          for (final chk in finalCheckpoints) {
            expect(
              chk['status'],
              equals('completed'),
              reason: 'Checkpoint ${chk['sequence']} must be completed',
            );
          }

          // MANDATORY TERMINAL ASSERTION:
          expect(
            finalData['status'],
            equals('delivered'),
            reason:
                'Terminal session status MUST become DELIVERED after Checkpoint 4 completes',
          );

          // ─── 8. DRIFT RECONCILIATION & DASHBOARD VERIFICATION ─────────────
          await assignmentRepo.refreshAssignmentById(sessionId);

          final localSession = await db.shippingSessionsDao.getSessionById(
            sessionId,
          );
          expect(localSession, isNotNull);
          expect(localSession!.status, equals('delivered'));

          final localCheckpoints = await db.sessionCheckpointsDao
              .getCheckpointsForSession(sessionId);
          expect(localCheckpoints.length, equals(4));
          for (final lc in localCheckpoints) {
            expect(lc.status, equals('completed'));
          }

          // Verify Dashboard computes deliveredTodayCount = at least 1
          final dashboardSummary = await dashboardRepo.getDashboardSummary();
          expect(dashboardSummary.deliveredTodayCount, greaterThanOrEqualTo(1));
        },
      );
    },
  );
}
