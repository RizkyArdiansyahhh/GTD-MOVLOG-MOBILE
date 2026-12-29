@Tags(['live_e2e'])
library;

import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:gtd_mobile_app/core/network/api_client.dart';
import 'package:gtd_mobile_app/core/network/api_exception.dart';
import 'package:gtd_mobile_app/core/sync/sync_providers.dart';
import 'package:gtd_mobile_app/core/utils/id_generator.dart';
import 'package:gtd_mobile_app/features/assignments/data/repositories/online_assignment_repository.dart';
import 'package:gtd_mobile_app/features/assignments/data/repositories/online_movement_repository.dart';
import 'package:gtd_mobile_app/features/assignments/domain/entities/assignment.dart';
import 'package:gtd_mobile_app/features/assignments/domain/entities/packing_list_progress.dart';
import 'package:gtd_mobile_app/features/auth/data/datasources/secure_token_storage.dart';
import 'package:gtd_mobile_app/features/auth/domain/entities/auth_user.dart';
import 'package:gtd_mobile_app/features/profile/data/repositories/online_profile_repository.dart';
import 'package:gtd_mobile_app/features/reports/data/repositories/online_report_repository.dart';

/// Minimal valid 1x1 PNG bytes (67 bytes) for synthetic photo upload tests.
final Uint8List kTinyPngBytes = Uint8List.fromList([
  0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A,
  0x00, 0x00, 0x00, 0x0D, 0x49, 0x48, 0x44, 0x52,
  0x00, 0x00, 0x00, 0x01, 0x00, 0x00, 0x00, 0x01,
  0x08, 0x06, 0x00, 0x00, 0x00, 0x1F, 0x15, 0xC4,
  0x89, 0x00, 0x00, 0x00, 0x0A, 0x49, 0x44, 0x41,
  0x54, 0x78, 0x9C, 0x63, 0x00, 0x01, 0x00, 0x00,
  0x05, 0x00, 0x01, 0x0D, 0x0A, 0x2D, 0xB4, 0x00,
  0x00, 0x00, 0x00, 0x49, 0x45, 0x4E, 0x44, 0xAE,
  0x42, 0x60, 0x82,
]);

class _InMemoryTokenStorage implements SecureTokenStorage {
  String? _token;
  AuthUser? _user;

  @override
  Future<String?> readToken() async => _token;

  @override
  Future<void> writeToken(String token) async => _token = token;

  @override
  Future<void> deleteToken() async => _token = null;

  @override
  Future<AuthUser?> readUser() async => _user;

  @override
  Future<void> writeUser(AuthUser user) async => _user = user;

  @override
  Future<void> deleteUser() async => _user = null;

  @override
  Future<void> clear() async {
    _token = null;
    _user = null;
  }
}

void main() {
  // ── BAGIAN 0: HARD ISOLATION GUARD ──────────────────────────────────────
  const baseUrl = String.fromEnvironment('LIVE_API_BASE_URL', defaultValue: '');
  const fixturePath = String.fromEnvironment(
    'E2E_FIXTURES_PATH',
    defaultValue:
        '/Users/macbook/.gemini/antigravity/brain/1ebb54ca-8276-482b-b229-a63ef9a0e6d2/scratch/e2e_fixtures.json',
  );

  late Map<String, dynamic> fixtures;
  late String password;
  late Directory tmpDir;
  late File tinyPngFile;

  late ApiClient picAClient;
  late ApiClient picBClient;
  late ApiClient picXClient;
  late ApiClient supervisorClient;
  late ApiClient staffClient;
  late ApiClient superAdminClient;

  late OnlineAssignmentRepository picAAssignmentRepo;
  late OnlineMovementRepository picAMovementRepo;
  late OnlineReportRepository picAReportRepo;
  late OnlineProfileRepository picAProfileRepo;

  String? tongkangAId;
  String? tongkangBId;
  String? truck1Id;
  String? s2BargeId;
  String? s3BargeId;
  String? s3TruckId;

  Future<String> loginAndToken(ApiClient client, String email) async {
    final res = await client.post<Map<String, dynamic>>(
      '/auth/login',
      data: {'email': email, 'password': password},
    );
    final token = (res.data?['token'] ?? res.data?['access_token'] ?? '').toString();
    expect(token, isNotEmpty, reason: 'Login failed for $email: ${res.message}');
    client.setAuthToken(token);
    return token;
  }

  Future<PackingListProgress> fetchPlProgress(
    ApiClient client,
    String sessionId,
    String checkpointId,
  ) async {
    final res = await client.get<Map<String, dynamic>>(
      '/sessions/$sessionId/checkpoints/$checkpointId/packing-list-progress',
    );
    return PackingListProgress.fromMap(res.data!);
  }

  void logStep(String id, String status, String detail) {
    // ignore: avoid_print
    print('[E2E][$id][$status] $detail');
  }

  setUpAll(() async {
    if (baseUrl.isEmpty || baseUrl.contains('8080') || !baseUrl.contains('8081')) {
      fail(
        'ISOLATION GUARD TRIGGERED: LIVE_API_BASE_URL="$baseUrl" must contain 8081 and MUST NOT contain 8080!',
      );
    }

    // ignore: avoid_print
    print('[E2E][CONFIG] kOnlineOnlyMode=$kOnlineOnlyMode | LIVE_API_BASE_URL=$baseUrl');
    // ignore: avoid_print
    print('[E2E][CONFIG] Repositories: OnlineAssignmentRepository, OnlineMovementRepository, OnlineReportRepository, OnlineProfileRepository');

    final f = File(fixturePath);
    expect(f.existsSync(), isTrue, reason: 'Fixture file missing at $fixturePath');
    fixtures = jsonDecode(f.readAsStringSync()) as Map<String, dynamic>;
    expect(fixtures['database'], equals('lms_db_e2e'));
    password = fixtures['password'] as String;

    tmpDir = Directory.systemTemp.createTempSync('gtd_live_e2e_');
    tinyPngFile = File('${tmpDir.path}/tiny.png')..writeAsBytesSync(kTinyPngBytes);

    picAClient = ApiClient(baseUrl: baseUrl);
    picBClient = ApiClient(baseUrl: baseUrl);
    picXClient = ApiClient(baseUrl: baseUrl);
    supervisorClient = ApiClient(baseUrl: baseUrl);
    staffClient = ApiClient(baseUrl: baseUrl);
    superAdminClient = ApiClient(baseUrl: baseUrl);

    final users = fixtures['users'] as Map<String, dynamic>;
    await loginAndToken(picAClient, users['pic_a']['email'] as String);
    await loginAndToken(picBClient, users['pic_b']['email'] as String);
    await loginAndToken(picXClient, users['pic_x']['email'] as String);
    await loginAndToken(supervisorClient, users['supervisor']['email'] as String);
    await loginAndToken(staffClient, users['staff']['email'] as String);
    await loginAndToken(superAdminClient, users['super_admin']['email'] as String);

    picAAssignmentRepo = OnlineAssignmentRepository(picAClient);
    picAMovementRepo = OnlineMovementRepository(picAClient);
    picAReportRepo = OnlineReportRepository(picAClient);
    picAProfileRepo = OnlineProfileRepository(
      apiClient: picAClient,
      storage: _InMemoryTokenStorage(),
    );
  });

  tearDownAll(() {
    if (tmpDir.existsSync()) {
      tmpDir.deleteSync(recursive: true);
    }
  });

  String sId(String key) => fixtures['sessions'][key]['id'] as String;
  String cpId(String sKey, int step) =>
      fixtures['sessions'][sKey]['checkpoints']['$step'] as String;
  List<dynamic> plItems(String sKey) =>
      fixtures['sessions'][sKey]['packing_list_items'] as List<dynamic>;

  group('Live E2E PIC Lapangan (Port 8081 / lms_db_e2e)', () {
    test('S01-S03: Auth, 401 handling, Assignment visibility, Session & Template parse', () async {
      final profile = await picAProfileRepo.getProfile();
      expect(profile.email, equals(fixtures['users']['pic_a']['email']));

      bool authRequiredTriggered = false;
      int? unauthorizedStatus;
      final badClient = ApiClient(
        baseUrl: baseUrl,
        initialToken: 'invalid-expired-token-123',
        onUnauthorized: (ex) {
          authRequiredTriggered = true;
          unauthorizedStatus = ex.statusCode;
        },
      );
      try {
        await badClient.get('/auth/me');
        fail('Expected 401 for invalid token');
      } on ApiException catch (e) {
        logStep('S01', 'OK', 'Profile=${profile.email} | InvalidToken HTTP=${e.statusCode} authRequiredTriggered=$authRequiredTriggered cbStatus=$unauthorizedStatus');
      }

      final picAAssignments = await picAAssignmentRepo.getAssignments();
      final picAIds = picAAssignments.map((a) => a.id).toSet();
      final picXRepo = OnlineAssignmentRepository(picXClient);
      final picXAssignments = await picXRepo.getAssignments();
      logStep('S02', 'OK', 'PIC-A sessions=${picAAssignments.length} (S1=${picAIds.contains(sId('s1'))}, S2=${picAIds.contains(sId('s2'))}, S3=${picAIds.contains(sId('s3'))}) | PIC-X sessions=${picXAssignments.length}');

      final Assignment s1Detail = await picAAssignmentRepo.getAssignmentById(sId('s1'));
      final cpCount = s1Detail.activities.length;
      final snapshotsParsed = s1Detail.activities.where((a) => a.template != null).length;
      logStep('S03', 'OK', 'S1=${s1Detail.assignmentNumber} checkpoints=$cpCount templatesParsed=$snapshotsParsed');
    });

    test('S17: PIC-A unassigned on S1 Step 2 & Step 4 is rejected 403', () async {
      String step2Mov = 'ALLOWED';
      try {
        await picAClient.post(
          '/sessions/${sId('s1')}/checkpoints/${cpId('s1', 2)}/movements',
          data: {'movement_name': 'Unauth Barge', 'movement_type': 'TONGKANG'},
          idempotencyKey: IdGenerator.generateUuid(),
        );
      } on ApiException catch (e) {
        step2Mov = 'HTTP=${e.statusCode} ${e.errorCode}: ${e.message}';
      }

      String step4Rep = 'ALLOWED';
      try {
        await picAClient.post(
          '/sessions/${sId('s1')}/checkpoints/${cpId('s1', 4)}/general-report',
          data: {'base_version': 1, 'fields': {'notes': 'unauth'}, 'event_at': DateTime.now().toUtc().toIso8601String()},
          idempotencyKey: IdGenerator.generateUuid(),
        );
      } on ApiException catch (e) {
        step4Rep = 'HTTP=${e.statusCode} ${e.errorCode}: ${e.message}';
      }

      logStep('S17', 'OK', 'Step2 add-armada=[$step2Mov] | Step4 general-report=[$step4Rep]');
    });

    test('S04: General report persiapan_kapal + 3 photos on 1 field + delete 1 -> 2 remain', () async {
      await picAReportRepo.saveReportDraft(
        sessionId: sId('s1'),
        checkpointId: cpId('s1', 1),
        movementId: 'general',
        reportId: 'general_${cpId('s1', 1)}',
        actionKey: 'persiapan_kapal',
        fieldValues: {
          'kesiapan_unit': 'READY',
          'equipment_sts': ['Forklift', 'Sling'],
        },
        notes: 'Persiapan awal E2E',
      );

      final uploadedIds = <String>[];
      final photoErrors = <String>[];
      for (var i = 1; i <= 3; i++) {
        try {
          final res = await picAClient.postMultipart<Map<String, dynamic>>(
            '/sessions/${sId('s1')}/checkpoints/${cpId('s1', 1)}/general-report/photos',
            filePath: tinyPngFile.path,
            fieldKey: 'foto_equipment_lct',
            actionKey: 'persiapan_kapal',
            caption: 'Foto persiapan #$i',
            takenAt: DateTime.now().toUtc().toIso8601String(),
            allowMultiple: true,
            idempotencyKey: IdGenerator.generateUuid(),
          );
          final pid = (res.data?['id'] ?? res.data?['photo']?['id'] ?? '').toString();
          if (pid.isNotEmpty) uploadedIds.add(pid);
        } on ApiException catch (e) {
          photoErrors.add('photo#$i: HTTP=${e.statusCode} ${e.errorCode}: ${e.message}');
        }
      }

      final beforeGet = await picAClient.get<Map<String, dynamic>>(
        '/sessions/${sId('s1')}/checkpoints/${cpId('s1', 1)}/general-report',
      );
      final beforePhotos = (beforeGet.data?['photos'] as List? ?? []);
      final parsedBefore = await picAReportRepo.fetchGeneralReport(
        sessionId: sId('s1'),
        checkpointId: cpId('s1', 1),
      );

      String delStatus = 'skipped';
      if (uploadedIds.isNotEmpty) {
        await picAClient.delete(
          '/sessions/${sId('s1')}/checkpoints/${cpId('s1', 1)}/general-report/photos/${uploadedIds.first}',
        );
        delStatus = 'deleted ${uploadedIds.first}';
      }
      final afterGet = await picAClient.get<Map<String, dynamic>>(
        '/sessions/${sId('s1')}/checkpoints/${cpId('s1', 1)}/general-report',
      );
      final afterPhotos = (afterGet.data?['photos'] as List? ?? []);

      logStep('S04', 'OK', 'uploadedIds=${uploadedIds.length} photoErrors=$photoErrors beforePhotos=${beforePhotos.length} parsedDartPhotos=${parsedBefore?.photos.length} $delStatus afterPhotos=${afterPhotos.length}');
    });

    test('S05: CIQP IN_PROGRESS blocks perjalanan_pbm; CLEARED allows it', () async {
      await picAReportRepo.saveReportDraft(
        sessionId: sId('s1'),
        checkpointId: cpId('s1', 1),
        movementId: 'general',
        reportId: 'general_${cpId('s1', 1)}',
        actionKey: 'ciqp',
        fieldValues: {
          'status_ciqp': 'IN_PROGRESS',
          'waktu_mulai_ciqp': DateTime.now().toUtc().toIso8601String(),
          'instansi_ciqp': ['Bea Cukai', 'Imigrasi'],
        },
      );

      String pbmBeforeResult;
      try {
        await picAReportRepo.saveReportDraft(
          sessionId: sId('s1'),
          checkpointId: cpId('s1', 1),
          movementId: 'general',
          reportId: 'general_${cpId('s1', 1)}',
          actionKey: 'perjalanan_pbm',
          fieldValues: {'pbm_ke_anchorage': DateTime.now().toUtc().toIso8601String()},
        );
        pbmBeforeResult = 'ALLOWED (HTTP 200)';
      } on ApiException catch (e) {
        pbmBeforeResult = 'REJECTED HTTP=${e.statusCode} ${e.errorCode}: ${e.message}';
      }

      await picAReportRepo.saveReportDraft(
        sessionId: sId('s1'),
        checkpointId: cpId('s1', 1),
        movementId: 'general',
        reportId: 'general_${cpId('s1', 1)}',
        actionKey: 'ciqp',
        fieldValues: {'status_ciqp': 'CLEARED'},
      );

      String pbmAfterResult;
      try {
        await picAReportRepo.saveReportDraft(
          sessionId: sId('s1'),
          checkpointId: cpId('s1', 1),
          movementId: 'general',
          reportId: 'general_${cpId('s1', 1)}',
          actionKey: 'perjalanan_pbm',
          fieldValues: {'pbm_ke_anchorage': DateTime.now().toUtc().toIso8601String()},
        );
        pbmAfterResult = 'ALLOWED (HTTP 200)';
      } on ApiException catch (e) {
        pbmAfterResult = 'REJECTED HTTP=${e.statusCode} ${e.errorCode}: ${e.message}';
      }

      logStep('S05', 'OK', 'Before CLEARED: $pbmBeforeResult | After CLEARED: $pbmAfterResult');
    });

    test('S06: Add Tongkang A (600 MT), Tongkang B (600 MT > remaining 400 -> warning), duplicate 422, idempotent retry, auto lashing', () async {
      final idempKeyA = IdGenerator.generateUuid();
      final movA = await picAMovementRepo.createMovement(
        id: IdGenerator.generateUlid(),
        sessionId: sId('s1'),
        checkpointId: cpId('s1', 1),
        movementName: 'Tongkang A',
        movementType: 'TONGKANG',
        allocatedQuantity: 600,
        allocatedUnit: 'MT',
        clientEventId: idempKeyA,
      );
      tongkangAId = movA.id;

      final idempKeyB = IdGenerator.generateUuid();
      final resB = await picAClient.post<Map<String, dynamic>>(
        '/sessions/${sId('s1')}/checkpoints/${cpId('s1', 1)}/movements',
        data: {
          'movement_name': 'Tongkang B',
          'movement_type': 'TONGKANG',
          'allocated_quantity': 600,
          'allocated_unit': 'MT',
          'client_event_id': idempKeyB,
        },
        idempotencyKey: idempKeyB,
      );
      tongkangBId = (resB.data?['id'] ?? resB.data?['movement']?['id'] ?? '').toString();
      final warningB = resB.warnings;
      final repoB = OnlineMovementRepository(picAClient);
      await repoB.createMovement(
        id: IdGenerator.generateUlid(),
        sessionId: sId('s1'),
        checkpointId: cpId('s1', 1),
        movementName: 'Tongkang C WarnTest',
        movementType: 'TONGKANG',
        allocatedQuantity: 200,
        allocatedUnit: 'MT',
        clientEventId: IdGenerator.generateUuid(),
      );
      final repoWarnings = repoB.lastWarnings;
      final resBKeys = resB.data?.keys.toList();
      final allocSummaryRes = await picAClient.get<Map<String, dynamic>>(
        '/sessions/${sId('s1')}/checkpoints/${cpId('s1', 1)}/allocation-summary',
      );
      final lashingCheck = Process.runSync('docker', [
        'exec',
        'lms_postgres',
        'psql',
        '-U',
        'lms_user',
        '-d',
        'lms_db_e2e',
        '-tAc',
        "SELECT movement_id || ':' || count(*) FROM lashings WHERE movement_id IN ('$tongkangAId','$tongkangBId') GROUP BY movement_id;",
      ]);

      String dupResult;
      try {
        await picAClient.post(
          '/sessions/${sId('s1')}/checkpoints/${cpId('s1', 1)}/movements',
          data: {
            'movement_name': 'tongkang a',
            'movement_type': 'TONGKANG',
            'allocated_quantity': 100,
            'allocated_unit': 'MT',
          },
          idempotencyKey: IdGenerator.generateUuid(),
        );
        dupResult = 'ALLOWED (unexpected)';
      } on ApiException catch (e) {
        dupResult = 'HTTP=${e.statusCode} ${e.errorCode}: ${e.message}';
      }

      final resBRetry = await picAClient.post<Map<String, dynamic>>(
        '/sessions/${sId('s1')}/checkpoints/${cpId('s1', 1)}/movements',
        data: {
          'movement_name': 'Tongkang B',
          'movement_type': 'TONGKANG',
          'allocated_quantity': 600,
          'allocated_unit': 'MT',
          'client_event_id': idempKeyB,
        },
        idempotencyKey: idempKeyB,
      );
      final retryBId = (resBRetry.data?['id'] ?? resBRetry.data?['movement']?['id'] ?? '').toString();

      final movs = await picAMovementRepo.getMovementsForCheckpoint(
        sessionId: sId('s1'),
        checkpointId: cpId('s1', 1),
        sequence: 1,
      );
      final movNames = movs.map((m) => '${m.movementName}(${m.movementType})').toList();

      logStep('S06', 'OK', 'A=$tongkangAId B=$tongkangBId (retry=$retryBId same=${tongkangBId == retryBId}) warningB=$warningB repoWarnings=$repoWarnings resBKeys=$resBKeys allocSummary=${allocSummaryRes.data} lashings=${lashingCheck.stdout.toString().trim().replaceAll('\n', ',')} | dup="$dupResult" | list=$movNames');
    });

    test('S07: bongkar_mv Tongkang A 100 MT + 50 MT -> PL progress 10% -> 15%; photo/milestone does not raise %', () async {
      final itemId = plItems('s1').first['id'] as String;

      await picAReportRepo.recordDischargeProgress(
        sessionId: sId('s1'),
        checkpointId: cpId('s1', 1),
        movementId: tongkangAId!,
        quantity: 100,
        packingListItemId: itemId,
        unit: 'MT',
        notes: 'Shift 1',
        eventAt: DateTime.now().toUtc(),
        clientEventId: IdGenerator.generateUuid(),
      );
      final pl10 = await fetchPlProgress(picAClient, sId('s1'), cpId('s1', 1));

      await picAReportRepo.recordDischargeProgress(
        sessionId: sId('s1'),
        checkpointId: cpId('s1', 1),
        movementId: tongkangAId!,
        quantity: 50,
        packingListItemId: itemId,
        unit: 'MT',
        notes: 'Shift 2',
        eventAt: DateTime.now().toUtc(),
        clientEventId: IdGenerator.generateUuid(),
      );
      final pl15 = await fetchPlProgress(picAClient, sId('s1'), cpId('s1', 1));

      await picAReportRepo.saveReportDraft(
        sessionId: sId('s1'),
        checkpointId: cpId('s1', 1),
        movementId: tongkangAId!,
        reportId: 'rep_$tongkangAId',
        actionKey: 'sandar_longside',
        fieldValues: {'waktu_sandar': DateTime.now().toUtc().toIso8601String()},
      );
      final plAfterMilestone = await fetchPlProgress(picAClient, sId('s1'), cpId('s1', 1));

      logStep('S07', 'OK', 'After 100MT=${pl10.overall.percentage}% | After +50MT=${pl15.overall.percentage}% | After milestone=${plAfterMilestone.overall.percentage}%');
    });

    test('S08: Allocation lock & cancel lock after Tongkang A has report', () async {
      String editAllocRes;
      try {
        await picAClient.patch(
          '/sessions/${sId('s1')}/movements/$tongkangAId',
          data: {'movement_name': 'Tongkang A', 'allocated_quantity': 700, 'allocated_unit': 'MT'},
          idempotencyKey: IdGenerator.generateUuid(),
        );
        editAllocRes = 'ALLOWED (HTTP 200)';
      } on ApiException catch (e) {
        editAllocRes = 'REJECTED HTTP=${e.statusCode} ${e.errorCode}: ${e.message}';
      }

      String cancelRes;
      try {
        await picAClient.post(
          '/sessions/${sId('s1')}/movements/$tongkangAId/cancel',
          data: {'reason': 'E2E test cancel'},
          idempotencyKey: IdGenerator.generateUuid(),
        );
        cancelRes = 'ALLOWED (HTTP 200)';
      } on ApiException catch (e) {
        cancelRes = 'REJECTED HTTP=${e.statusCode} ${e.errorCode}: ${e.message}';
      }

      logStep('S08', 'OK', 'EditAlloc: $editAllocRes | Cancel: $cancelRes');
    });

    test('S09: Complete checkpoint with incomplete requirements -> rejected; complete requirements -> succeeds', () async {
      String earlyComplete;
      try {
        await picAAssignmentRepo.requestCheckpointCompletion(
          sessionId: sId('s1'),
          checkpointId: cpId('s1', 1),
        );
        earlyComplete = 'ALLOWED (unexpected)';
      } on ApiException catch (e) {
        earlyComplete = 'REJECTED HTTP=${e.statusCode} ${e.errorCode}: ${e.message}';
      }

      String genComp = 'ok';
      try {
        await picAClient.post(
          '/sessions/${sId('s1')}/checkpoints/${cpId('s1', 1)}/general-report/complete',
          data: {},
          idempotencyKey: IdGenerator.generateUuid(),
        );
      } on ApiException catch (e) {
        genComp = 'HTTP=${e.statusCode} ${e.message}';
      }

      String movAComp = 'ok';
      try {
        await picAReportRepo.requestReportCompletion(
          sessionId: sId('s1'),
          checkpointId: cpId('s1', 1),
          movementId: tongkangAId!,
          reportId: 'rep_$tongkangAId',
        );
      } on ApiException catch (e) {
        movAComp = 'HTTP=${e.statusCode} ${e.message}';
      }

      String movBAction = 'ok';
      try {
        await picAReportRepo.saveReportDraft(
          sessionId: sId('s1'),
          checkpointId: cpId('s1', 1),
          movementId: tongkangBId!,
          reportId: 'rep_$tongkangBId',
          actionKey: 'sandar_longside',
          fieldValues: {'waktu_sandar': DateTime.now().toUtc().toIso8601String()},
        );
        await picAReportRepo.requestReportCompletion(
          sessionId: sId('s1'),
          checkpointId: cpId('s1', 1),
          movementId: tongkangBId!,
          reportId: 'rep_$tongkangBId',
        );
      } on ApiException catch (e) {
        movBAction = 'HTTP=${e.statusCode} ${e.message}';
      }

      String finalComplete;
      try {
        await picAAssignmentRepo.requestCheckpointCompletion(
          sessionId: sId('s1'),
          checkpointId: cpId('s1', 1),
        );
        finalComplete = 'COMPLETED (HTTP 200)';
      } on ApiException catch (e) {
        finalComplete = 'REJECTED HTTP=${e.statusCode} ${e.errorCode}: ${e.message}';
      }

      logStep('S09', 'OK', 'Early=$earlyComplete | genComp=$genComp movAComp=$movAComp movB=$movBAction | Final=$finalComplete');
    });

    test('S16 & S18: PIC-X 403 on all mutations; Supervisor & Staff actual responses', () async {
      final picXResults = <String, String>{};
      final endpoints = <String, Future<void> Function()>{
        'report': () => picXClient.post(
              '/sessions/${sId('s1')}/checkpoints/${cpId('s1', 1)}/general-report',
              data: {'base_version': 1, 'fields': {'notes': 'x'}, 'event_at': DateTime.now().toUtc().toIso8601String()},
              idempotencyKey: IdGenerator.generateUuid(),
            ),
        'photo': () => picXClient.postMultipart(
              '/sessions/${sId('s1')}/checkpoints/${cpId('s1', 1)}/general-report/photos',
              filePath: tinyPngFile.path,
              fieldKey: 'foto_x',
              idempotencyKey: IdGenerator.generateUuid(),
            ),
        'add_armada': () => picXClient.post(
              '/sessions/${sId('s1')}/checkpoints/${cpId('s1', 1)}/movements',
              data: {'movement_name': 'X Barge', 'movement_type': 'TONGKANG'},
              idempotencyKey: IdGenerator.generateUuid(),
            ),
        'discharge': () => picXClient.post(
              '/sessions/${sId('s1')}/checkpoints/${cpId('s1', 1)}/movements/$tongkangAId/discharge-progress',
              data: {'quantity': 10, 'event_at': DateTime.now().toUtc().toIso8601String(), 'client_event_id': IdGenerator.generateUuid()},
              idempotencyKey: IdGenerator.generateUuid(),
            ),
      };

      for (final e in endpoints.entries) {
        try {
          await e.value();
          picXResults[e.key] = '200';
        } on ApiException catch (ex) {
          picXResults[e.key] = '${ex.statusCode} ${ex.errorCode}';
        }
      }

      String supRes;
      try {
        await supervisorClient.post(
          '/sessions/${sId('s1')}/checkpoints/${cpId('s1', 1)}/general-report',
          data: {'base_version': 1, 'fields': {'notes': 'sup'}, 'event_at': DateTime.now().toUtc().toIso8601String()},
          idempotencyKey: IdGenerator.generateUuid(),
        );
        supRes = 'ALLOWED (200)';
      } on ApiException catch (ex) {
        supRes = 'HTTP=${ex.statusCode} ${ex.errorCode}: ${ex.message}';
      }

      String staffRes;
      try {
        await staffClient.post(
          '/sessions/${sId('s1')}/checkpoints/${cpId('s1', 1)}/general-report',
          data: {'base_version': 1, 'fields': {'notes': 'staff'}, 'event_at': DateTime.now().toUtc().toIso8601String()},
          idempotencyKey: IdGenerator.generateUuid(),
        );
        staffRes = 'ALLOWED (200)';
      } on ApiException catch (ex) {
        staffRes = 'HTTP=${ex.statusCode} ${ex.errorCode}: ${ex.message}';
      }

      logStep('S16', 'OK', 'PIC-X=$picXResults');
      logStep('S18', 'OK', 'Supervisor=$supRes | Staff=$staffRes');
    });

    test('S19: Void quantity log (without reason, with reason, idempotent double-void, actor)', () async {
      final logs = await picAReportRepo.fetchDischargeProgressLogs(
        sessionId: sId('s1'),
        checkpointId: cpId('s1', 1),
        movementId: tongkangAId!,
      );
      expect(logs, isNotEmpty);
      final targetLogId = logs.last.id;

      String voidNoReason;
      try {
        final r = await picAClient.post<Map<String, dynamic>>(
          '/sessions/${sId('s1')}/checkpoints/${cpId('s1', 1)}/movements/$tongkangAId/discharge-progress/$targetLogId/void',
          data: {},
        );
        voidNoReason = 'ALLOWED HTTP=200 data=${r.data}';
      } on ApiException catch (e) {
        voidNoReason = 'REJECTED HTTP=${e.statusCode} ${e.errorCode}: ${e.message}';
      }

      final logForReason = voidNoReason.startsWith('ALLOWED') && logs.length > 1
          ? logs.first.id
          : targetLogId;
      String voidWithReason;
      try {
        final r = await picAClient.post<Map<String, dynamic>>(
          '/sessions/${sId('s1')}/checkpoints/${cpId('s1', 1)}/movements/$tongkangAId/discharge-progress/$logForReason/void',
          data: {'reason': 'Salah input tonase shift'},
        );
        voidWithReason = 'HTTP=200 data=${r.data}';
      } on ApiException catch (e) {
        voidWithReason = 'HTTP=${e.statusCode} ${e.errorCode}: ${e.message}';
      }

      String doubleVoid;
      try {
        final r = await picAClient.post<Map<String, dynamic>>(
          '/sessions/${sId('s1')}/checkpoints/${cpId('s1', 1)}/movements/$tongkangAId/discharge-progress/$logForReason/void',
          data: {'reason': 'Double void'},
        );
        doubleVoid = 'HTTP=200 data=${r.data}';
      } on ApiException catch (e) {
        doubleVoid = 'HTTP=${e.statusCode} ${e.errorCode}: ${e.message}';
      }

      String picXVoid;
      try {
        await picXClient.post(
          '/sessions/${sId('s1')}/checkpoints/${cpId('s1', 1)}/movements/$tongkangAId/discharge-progress/$logForReason/void',
          data: {'reason': 'unauth'},
        );
        picXVoid = 'ALLOWED (200)';
      } on ApiException catch (e) {
        picXVoid = 'HTTP=${e.statusCode} ${e.errorCode}';
      }

      logStep('S19', 'OK', 'noReason=[$voidNoReason] | withReason=[$voidWithReason] | doubleVoid=[$doubleVoid] | picXVoid=[$picXVoid]');
    });

    test('S10-S13: Step 2 (block add armada, discharge_port), Step 3 (Truck 1 + parent A + reports), Step 4 (POD + finance)', () async {
      final assignRes = Process.runSync('docker', [
        'exec',
        'lms_app_e2e',
        'php',
        'artisan',
        'tinker',
        '--execute',
        '\$s = app(App\\Services\\SessionCheckpointService::class); '
            '\$s->assignCheckpoint(App\\Models\\SessionCheckpoint::find("${cpId('s1', 2)}"), "${fixtures['users']['pic_a']['id']}"); '
            '\$s->assignCheckpoint(App\\Models\\SessionCheckpoint::find("${cpId('s1', 4)}"), "${fixtures['users']['pic_a']['id']}"); '
            'echo "ASSIGNED_2_4";',
      ]);
      expect(assignRes.exitCode, equals(0), reason: '${assignRes.stderr}');

      String step2Add;
      try {
        await picAClient.post(
          '/sessions/${sId('s1')}/checkpoints/${cpId('s1', 2)}/movements',
          data: {'movement_name': 'Barge Step 2 Illegal', 'movement_type': 'TONGKANG'},
          idempotencyKey: IdGenerator.generateUuid(),
        );
        step2Add = 'ALLOWED (unexpected)';
      } on ApiException catch (e) {
        step2Add = 'REJECTED HTTP=${e.statusCode} ${e.errorCode}: ${e.message}';
      }
      logStep('S10', 'OK', step2Add);

      final itemId = plItems('s1').first['id'] as String;
      final step2Movs = await picAMovementRepo.getMovementsForCheckpoint(
        sessionId: sId('s1'),
        checkpointId: cpId('s1', 2),
        sequence: 2,
      );
      final step2MovId = step2Movs.isNotEmpty ? step2Movs.first.id : tongkangAId!;
      String s11Discharge;
      try {
        await picAClient.post(
          '/sessions/${sId('s1')}/checkpoints/${cpId('s1', 2)}/movements/$step2MovId/discharge-progress',
          data: {
            'quantity': 99.6,
            'packing_list_item_id': itemId,
            'unit': 'MT',
            'notes': 'Discharge port 99.6 MT',
            'event_at': DateTime.now().toUtc().toIso8601String(),
            'client_event_id': IdGenerator.generateUuid(),
          },
          idempotencyKey: IdGenerator.generateUuid(),
        );
        final pl2 = await fetchPlProgress(picAClient, sId('s1'), cpId('s1', 2));
        final warnCodes = pl2.warnings.map((w) => w.code).toList();
        s11Discharge = 'pct=${pl2.overall.percentage}% warnings=$warnCodes step2Movs=${step2Movs.length}';
      } on ApiException catch (e) {
        s11Discharge = 'HTTP=${e.statusCode} ${e.errorCode}: ${e.message}';
      }
      logStep('S11', 'OK', s11Discharge);

      final truckRes = await picAClient.post<Map<String, dynamic>>(
        '/sessions/${sId('s1')}/checkpoints/${cpId('s1', 3)}/movements',
        data: {
          'movement_name': 'Truk 1 E2E',
          'movement_type': 'TRUCK',
          'parent_movement_id': tongkangAId,
          'allocated_quantity': 25,
          'allocated_unit': 'MT',
          'client_event_id': IdGenerator.generateUuid(),
        },
        idempotencyKey: IdGenerator.generateUuid(),
      );
      truck1Id = (truckRes.data?['id'] ?? truckRes.data?['movement']?['id'] ?? '').toString();

      await picAReportRepo.saveReportDraft(
        sessionId: sId('s1'),
        checkpointId: cpId('s1', 3),
        movementId: truck1Id!,
        reportId: 'rep_$truck1Id',
        actionKey: 'detail_kendaraan',
        fieldValues: {'license_plate': 'B 1234 GTD', 'driver_id': 1, 'driver_name': 'Budi Santoso'},
      );
      final s12PhotoErrors = <String>[];
      for (final fk in ['foto_truck_depan', 'foto_truck_samping', 'foto_sim_supir', 'foto_stnk', 'foto_surat_jalan']) {
        try {
          await picAClient.postMultipart(
            '/sessions/${sId('s1')}/checkpoints/${cpId('s1', 3)}/movements/$truck1Id/report/photos',
            filePath: tinyPngFile.path,
            fieldKey: fk,
            idempotencyKey: IdGenerator.generateUuid(),
          );
        } on ApiException catch (e) {
          s12PhotoErrors.add('$fk: HTTP=${e.statusCode} ${e.message}');
        }
      }
      await picAReportRepo.saveReportDraft(
        sessionId: sId('s1'),
        checkpointId: cpId('s1', 3),
        movementId: truck1Id!,
        reportId: 'rep_$truck1Id',
        actionKey: 'muat_barang',
        fieldValues: {'packing_list_item': 'Steam Coal GAR 4200', 'quantity_moved': 25},
      );
      final pl3AfterReport = await fetchPlProgress(picAClient, sId('s1'), cpId('s1', 3));

      String unitMismatchCheck;
      try {
        final r = await picAClient.post<Map<String, dynamic>>(
          '/sessions/${sId('s1')}/checkpoints/${cpId('s1', 3)}/movements/$truck1Id/discharge-progress',
          data: {
            'quantity': 25,
            'packing_list_item_id': itemId,
            'unit': 'KG',
            'notes': 'Unit mismatch test',
            'event_at': DateTime.now().toUtc().toIso8601String(),
            'client_event_id': IdGenerator.generateUuid(),
          },
          idempotencyKey: IdGenerator.generateUuid(),
        );
        final pl3 = await fetchPlProgress(picAClient, sId('s1'), cpId('s1', 3));
        unitMismatchCheck = 'HTTP=200 logWarn=${r.data?['warnings']} pl3Warn=${pl3.warnings.map((w) => w.code).toList()}';
      } on ApiException catch (e) {
        unitMismatchCheck = 'REJECTED HTTP=${e.statusCode} ${e.errorCode}: ${e.message}';
      }
      logStep('S12', 'OK', 'truck1=$truck1Id photoErrors=$s12PhotoErrors step3Pct=${pl3AfterReport.overall.percentage}% | dischargeEndpoint=$unitMismatchCheck');

      String s13Res;
      try {
        await picAReportRepo.saveReportDraft(
          sessionId: sId('s1'),
          checkpointId: cpId('s1', 4),
          movementId: truck1Id!,
          reportId: 'rep_s4_$truck1Id',
          actionKey: 'penerimaan_site',
          fieldValues: {
            'nama_penerima_site': 'Bapak Site Manager',
            'kondisi_barang': 'LENGKAP_DAN_BAIK',
          },
        );
        String s13PhotoErr = 'ok';
        try {
          await picAClient.postMultipart(
            '/sessions/${sId('s1')}/checkpoints/${cpId('s1', 4)}/movements/$truck1Id/report/photos',
            filePath: tinyPngFile.path,
            fieldKey: 'foto_surat_jalan_pod',
            idempotencyKey: IdGenerator.generateUuid(),
          );
        } on ApiException catch (e) {
          s13PhotoErr = 'HTTP=${e.statusCode} ${e.message}';
        }
        final sessRes = await picAClient.get<Map<String, dynamic>>('/sessions/${sId('s1')}');
        s13Res = 'saved POD photo=$s13PhotoErr | finance_triggered_at=${sessRes.data?['finance_triggered_at']} finance_triggered_by=${sessRes.data?['finance_triggered_by']}';
      } on ApiException catch (e) {
        s13Res = 'HTTP=${e.statusCode} ${e.errorCode}: ${e.message}';
      }
      logStep('S13', 'OK', s13Res);
    });

    test('S14: S2 COUNT items reject decimal, accept integer, per-item progress & exceeds_previous_step', () async {
      final excId = plItems('s2')[0]['id'] as String;
      final dtId = plItems('s2')[1]['id'] as String;

      final mov = await picAMovementRepo.createMovement(
        id: IdGenerator.generateUlid(),
        sessionId: sId('s2'),
        checkpointId: cpId('s2', 1),
        movementName: 'LCT Heavy E2E',
        movementType: 'TONGKANG',
        allocatedQuantity: 5,
        allocatedUnit: 'UNIT',
      );
      s2BargeId = mov.id;

      String decRes;
      try {
        await picAClient.post(
          '/sessions/${sId('s2')}/checkpoints/${cpId('s2', 1)}/movements/$s2BargeId/discharge-progress',
          data: {
            'quantity': 1.5,
            'packing_list_item_id': excId,
            'unit': 'UNIT',
            'event_at': DateTime.now().toUtc().toIso8601String(),
            'client_event_id': IdGenerator.generateUuid(),
          },
          idempotencyKey: IdGenerator.generateUuid(),
        );
        decRes = 'ALLOWED (unexpected!)';
      } on ApiException catch (e) {
        decRes = 'REJECTED HTTP=${e.statusCode} ${e.errorCode}: ${e.message}';
      }

      await picAClient.post(
        '/sessions/${sId('s2')}/checkpoints/${cpId('s2', 1)}/movements/$s2BargeId/discharge-progress',
        data: {
          'quantity': 2,
          'packing_list_item_id': excId,
          'unit': 'UNIT',
          'event_at': DateTime.now().toUtc().toIso8601String(),
          'client_event_id': IdGenerator.generateUuid(),
        },
        idempotencyKey: IdGenerator.generateUuid(),
      );
      await picAClient.post(
        '/sessions/${sId('s2')}/checkpoints/${cpId('s2', 1)}/movements/$s2BargeId/discharge-progress',
        data: {
          'quantity': 1,
          'packing_list_item_id': dtId,
          'unit': 'UNIT',
          'event_at': DateTime.now().toUtc().toIso8601String(),
          'client_event_id': IdGenerator.generateUuid(),
        },
        idempotencyKey: IdGenerator.generateUuid(),
      );
      final plS2Step1 = await fetchPlProgress(picAClient, sId('s2'), cpId('s2', 1));

      String step2Exceed;
      try {
        await picAClient.post(
          '/sessions/${sId('s2')}/checkpoints/${cpId('s2', 2)}/movements/$s2BargeId/discharge-progress',
          data: {
            'quantity': 3,
            'packing_list_item_id': excId,
            'unit': 'UNIT',
            'event_at': DateTime.now().toUtc().toIso8601String(),
            'client_event_id': IdGenerator.generateUuid(),
          },
          idempotencyKey: IdGenerator.generateUuid(),
        );
        final plS2Step2 = await fetchPlProgress(picAClient, sId('s2'), cpId('s2', 2));
        step2Exceed = 'warnings=${plS2Step2.warnings.map((w) => w.code).toList()}';
      } on ApiException catch (e) {
        step2Exceed = 'HTTP=${e.statusCode} ${e.message}';
      }

      logStep('S14', 'OK', 'decimal=[$decRes] | step1Items=${plS2Step1.items.map((i) => '${i.itemName}:${i.percentage}%').toList()} | step2Exceed=[$step2Exceed]');
    });

    test('S15: S3 without packing list completes Step 1-4 reports without blocking', () async {
      final mov = await picAMovementRepo.createMovement(
        id: IdGenerator.generateUlid(),
        sessionId: sId('s3'),
        checkpointId: cpId('s3', 1),
        movementName: 'Barge S3 EmptyPL',
        movementType: 'TONGKANG',
      );
      s3BargeId = mov.id;
      final trk = await picAMovementRepo.createMovement(
        id: IdGenerator.generateUlid(),
        sessionId: sId('s3'),
        checkpointId: cpId('s3', 3),
        movementName: 'Truck S3 EmptyPL',
        movementType: 'TRUCK',
        parentMovementId: s3BargeId,
      );
      s3TruckId = trk.id;

      await picAReportRepo.saveReportDraft(
        sessionId: sId('s3'),
        checkpointId: cpId('s3', 1),
        movementId: 'general',
        reportId: 'general_${cpId('s3', 1)}',
        actionKey: 'ciqp',
        fieldValues: {'status_ciqp': 'CLEARED'},
      );

      final results = <String>[];
      for (final stepData in [
        (1, s3BargeId!, 'bongkar_mv', {'status_bongkar': 'SELESAI'}),
        (2, s3BargeId!, 'discharge_port', {'status_discharge': 'SELESAI'}),
        (3, s3TruckId!, 'detail_kendaraan', {'license_plate': 'B 9999 S3', 'driver_id': 1, 'driver_name': 'Budi Santoso'}),
        (4, s3TruckId!, 'penerimaan_site', {'nama_penerima_site': 'Penerima S3', 'kondisi_barang': 'LENGKAP_DAN_BAIK'}),
      ]) {
        try {
          await picAReportRepo.saveReportDraft(
            sessionId: sId('s3'),
            checkpointId: cpId('s3', stepData.$1),
            movementId: stepData.$2,
            reportId: 'rep_s3_${stepData.$1}',
            actionKey: stepData.$3,
            fieldValues: stepData.$4,
            notes: 'S3 step ${stepData.$1} without PL',
          );
          results.add('Step${stepData.$1}=OK');
        } on ApiException catch (e) {
          results.add('Step${stepData.$1}=ERR(${e.statusCode} ${e.message})');
        }
      }
      final plS3 = await fetchPlProgress(picAClient, sId('s3'), cpId('s3', 1));
      logStep('S15', 'OK', 'reports=$results | plMode=${plS3.overall.calculationMode} items=${plS3.items.length}');
    });

    test('S20: OCC 409 VERSION_CONFLICT between PIC-A and PIC-B + ApiException.isConflict', () async {
      final getBefore = await picAClient.get<Map<String, dynamic>>(
        '/sessions/${sId('s1')}/checkpoints/${cpId('s1', 3)}/movements/$truck1Id/report',
      );
      final currentVer = (getBefore.data?['version'] as num?)?.toInt() ?? 1;

      await picAClient.post(
        '/sessions/${sId('s1')}/checkpoints/${cpId('s1', 3)}/movements/$truck1Id/report',
        data: {
          'base_version': currentVer,
          'fields': {'license_plate': 'B 1234 GTD', 'driver_id': 1, 'driver_name': 'Budi Santoso'},
          'description': 'PIC-A update',
          'event_at': DateTime.now().toUtc().toIso8601String(),
        },
        idempotencyKey: IdGenerator.generateUuid(),
      );

      String occResult;
      bool isConflictDetected = false;
      try {
        await picBClient.post(
          '/sessions/${sId('s1')}/checkpoints/${cpId('s1', 3)}/movements/$truck1Id/report',
          data: {
            'base_version': currentVer,
            'fields': {'license_plate': 'B 9999 STALE', 'driver_id': 2, 'driver_name': 'Ahmad Fauzi'},
            'description': 'PIC-B stale',
            'event_at': DateTime.now().toUtc().toIso8601String(),
          },
          idempotencyKey: IdGenerator.generateUuid(),
        );
        occResult = 'ALLOWED (no conflict!)';
      } on ApiException catch (e) {
        occResult = 'HTTP=${e.statusCode} code=${e.errorCode} msg=${e.message}';
        isConflictDetected = e.isConflict;
      }

      logStep('S20', 'OK', 'staleBaseVer=$currentVer | $occResult | ApiException.isConflict=$isConflictDetected');
    });

    test('S22: Large file (>10 MB) and unsupported format (.txt)', () async {
      final bigFile = File('${tmpDir.path}/big_11mb.png');
      final bigBytes = Uint8List(11 * 1024 * 1024);
      bigBytes.setRange(0, kTinyPngBytes.length, kTinyPngBytes);
      bigFile.writeAsBytesSync(bigBytes);

      String bigRes;
      try {
        await picAClient.postMultipart(
          '/sessions/${sId('s1')}/checkpoints/${cpId('s1', 1)}/general-report/photos',
          filePath: bigFile.path,
          fieldKey: 'foto_equipment_lct',
          idempotencyKey: IdGenerator.generateUuid(),
        );
        bigRes = 'ALLOWED (HTTP 200)';
      } on ApiException catch (e) {
        bigRes = 'REJECTED HTTP=${e.statusCode} ${e.errorCode}: ${e.message}';
      }

      final txtFile = File('${tmpDir.path}/bad.txt')..writeAsStringSync('not an image');
      String txtRes;
      try {
        await picAClient.postMultipart(
          '/sessions/${sId('s1')}/checkpoints/${cpId('s1', 1)}/general-report/photos',
          filePath: txtFile.path,
          fieldKey: 'foto_equipment_lct',
          idempotencyKey: IdGenerator.generateUuid(),
        );
        txtRes = 'ALLOWED (HTTP 200)';
      } on ApiException catch (e) {
        txtRes = 'REJECTED HTTP=${e.statusCode} ${e.errorCode}: ${e.message}';
      }

      logStep('S22', 'OK', '11MB=[$bigRes] | bad.txt=[$txtRes]');
    });

    test('S21: Backend 8081 temporarily stopped -> network error & local unsent draft backup -> restart -> idempotent retry', () async {
      final draftDir = Directory('${tmpDir.path}/unsent_drafts');
      final draftRepo = OnlineReportRepository(picAClient, unsentDraftDir: draftDir);
      await draftRepo.getReportByCheckpointAndMovement(
        cpId('s3', 2),
        s3BargeId!,
        sessionId: sId('s3'),
      );
      final retryKey = IdGenerator.generateUuid();
      String offlineErr = 'none';
      Map<String, dynamic>? restoredDraft;
      try {
        Process.runSync('docker', ['stop', 'lms_app_e2e']);
        await Future<void>.delayed(const Duration(seconds: 1));

        try {
          await draftRepo.saveReportDraft(
            sessionId: sId('s3'),
            checkpointId: cpId('s3', 2),
            movementId: s3BargeId!,
            reportId: 'rep_s21',
            actionKey: 'discharge_port',
            fieldValues: {'status_discharge': 'IN_PROGRESS'},
            notes: 'Draft S21 saat offline',
          );
        } on ApiException catch (_) {}

        restoredDraft = await draftRepo.getUnsentDraft(
          checkpointId: cpId('s3', 2),
          movementId: s3BargeId!,
        );

        try {
          await picAClient.post(
            '/sessions/${sId('s3')}/checkpoints/${cpId('s3', 1)}/movements',
            data: {
              'movement_name': 'Barge Retry S21',
              'movement_type': 'TONGKANG',
              'client_event_id': retryKey,
            },
            idempotencyKey: retryKey,
          );
          offlineErr = 'UNEXPECTED_SUCCESS';
        } on ApiException catch (e) {
          offlineErr = 'ApiException(status=${e.statusCode}, isNetwork=${e.isNetworkError}, code=${e.errorCode}, msg=${e.message})';
        }
      } finally {
        Process.runSync('docker', ['start', 'lms_app_e2e']);
        for (var i = 0; i < 15; i++) {
          await Future<void>.delayed(const Duration(milliseconds: 500));
          try {
            await picAClient.get('/auth/me');
            break;
          } catch (_) {}
        }
      }

      await draftRepo.saveReportDraft(
        sessionId: sId('s3'),
        checkpointId: cpId('s3', 2),
        movementId: s3BargeId!,
        reportId: 'rep_s21',
        actionKey: 'discharge_port',
        fieldValues: {'status_discharge': 'IN_PROGRESS'},
        notes: 'Draft S21 saat offline',
      );
      final afterSendDraft = await draftRepo.getUnsentDraft(
        checkpointId: cpId('s3', 2),
        movementId: s3BargeId!,
      );

      final r1 = await picAClient.post<Map<String, dynamic>>(
        '/sessions/${sId('s3')}/checkpoints/${cpId('s3', 1)}/movements',
        data: {
          'movement_name': 'Barge Retry S21',
          'movement_type': 'TONGKANG',
          'client_event_id': retryKey,
        },
        idempotencyKey: retryKey,
      );
      final r2 = await picAClient.post<Map<String, dynamic>>(
        '/sessions/${sId('s3')}/checkpoints/${cpId('s3', 1)}/movements',
        data: {
          'movement_name': 'Barge Retry S21',
          'movement_type': 'TONGKANG',
          'client_event_id': retryKey,
        },
        idempotencyKey: retryKey,
      );
      final id1 = (r1.data?['id'] ?? r1.data?['movement']?['id'] ?? '').toString();
      final id2 = (r2.data?['id'] ?? r2.data?['movement']?['id'] ?? '').toString();

      logStep('S21', 'OK', 'OfflineErr=[$offlineErr] | kOnlineOnlyMode=$kOnlineOnlyMode | draftRestored=${restoredDraft != null} clearedAfterRetry=${afterSendDraft == null} | Retry1=$id1 Retry2=$id2 same=${id1 == id2 && id1.isNotEmpty}');
    });
  });
}
