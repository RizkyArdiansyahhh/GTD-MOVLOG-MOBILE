import 'dart:convert';
import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gtd_mobile_app/core/database/app_database.dart';
import 'package:gtd_mobile_app/features/reports/data/repositories/offline_report_repository.dart';

void main() {
  late AppDatabase db;
  late OfflineReportRepository repository;

  setUp(() async {
    db = AppDatabase(
      NativeDatabase.memory(
        setup: (rawDb) => rawDb.execute('PRAGMA foreign_keys = ON;'),
      ),
    );
    repository = OfflineReportRepository(db);

    // Setup Session
    await db.shippingSessionsDao.insertSession(
      const ShippingSessionsTableCompanion(
        id: Value('sess_01'),
        assignmentNo: Value('ASN-001'),
        cargoName: Value('Batubara'),
        totalQuantity: Value(50000.0),
        unit: Value('MT'),
        status: Value('in_progress'),
        customerName: Value('PT Energi Makmur'),
      ),
    );

    // Setup 4 Checkpoints
    for (int i = 1; i <= 4; i++) {
      await db.sessionCheckpointsDao.insertCheckpoint(
        SessionCheckpointsTableCompanion(
          id: Value('chk_step_$i'),
          shippingSessionId: const Value('sess_01'),
          sequence: Value(i),
          name: Value('Step $i'),
          status: const Value('in_progress'),
          templateSnapshot: const Value(
            '{"template_name": "Test Template", "fields": []}',
          ),
        ),
      );
    }

    // Setup Movement M1 (Tongkang)
    await db.movementsDao.insertMovement(
      const MovementsTableCompanion(
        id: Value('mov_tongkang_01'),
        originCheckpointId: Value('chk_step_1'),
        movementName: Value('TB Semar'),
        movementType: Value('TONGKANG'),
        status: Value('in_progress'),
      ),
    );

    // Setup Movement M2 (Truck)
    await db.movementsDao.insertMovement(
      const MovementsTableCompanion(
        id: Value('mov_truck_01'),
        originCheckpointId: Value('chk_step_3'),
        parentMovementId: Value('mov_tongkang_01'),
        movementName: Value('DT-1001'),
        movementType: Value('TRUCK'),
        status: Value('in_progress'),
      ),
    );
  });

  tearDown(() async {
    await db.close();
  });

  group('OfflineReportRepository Tests', () {
    test(
      'Step 1 & Step 2 reports coexist for the same Movement M1 (and Step 3 & 4 for M2)',
      () async {
        // Step 1 Report for M1
        await db.reportsDao.insertReport(
          const ReportsTableCompanion(
            id: Value('rep_step1_m1'),
            sessionCheckpointId: Value('chk_step_1'),
            movementId: Value('mov_tongkang_01'),
            status: Value('completed'),
          ),
        );

        // Step 2 Report for EXACT SAME M1
        await db.reportsDao.insertReport(
          const ReportsTableCompanion(
            id: Value('rep_step2_m1'),
            sessionCheckpointId: Value('chk_step_2'),
            movementId: Value('mov_tongkang_01'),
            status: Value('in_progress'),
          ),
        );

        // Step 3 Report for M2
        await db.reportsDao.insertReport(
          const ReportsTableCompanion(
            id: Value('rep_step3_m2'),
            sessionCheckpointId: Value('chk_step_3'),
            movementId: Value('mov_truck_01'),
            status: Value('completed'),
          ),
        );

        // Step 4 Report for EXACT SAME M2
        await db.reportsDao.insertReport(
          const ReportsTableCompanion(
            id: Value('rep_step4_m2'),
            sessionCheckpointId: Value('chk_step_4'),
            movementId: Value('mov_truck_01'),
            status: Value('in_progress'),
          ),
        );

        final r1 = await db.reportsDao.getReportForCheckpointAndMovement(
          'chk_step_1',
          'mov_tongkang_01',
        );
        final r2 = await db.reportsDao.getReportForCheckpointAndMovement(
          'chk_step_2',
          'mov_tongkang_01',
        );
        final r3 = await db.reportsDao.getReportForCheckpointAndMovement(
          'chk_step_3',
          'mov_truck_01',
        );
        final r4 = await db.reportsDao.getReportForCheckpointAndMovement(
          'chk_step_4',
          'mov_truck_01',
        );

        expect(r1, isNotNull);
        expect(r2, isNotNull);
        expect(r3, isNotNull);
        expect(r4, isNotNull);
        expect(r1!.id, equals('rep_step1_m1'));
        expect(r2!.id, equals('rep_step2_m1'));
        expect(r3!.id, equals('rep_step3_m2'));
        expect(r4!.id, equals('rep_step4_m2'));
      },
    );

    test(
      'saveReportDraft saves fields, notes, GPS, and coalesces outbox rows',
      () async {
        await db.reportsDao.insertReport(
          const ReportsTableCompanion(
            id: Value('rep_draft_test'),
            sessionCheckpointId: Value('chk_step_1'),
            movementId: Value('mov_tongkang_01'),
            status: Value('in_progress'),
          ),
        );

        // Save draft 1st time
        await repository.saveReportDraft(
          sessionId: 'sess_01',
          checkpointId: 'chk_step_1',
          movementId: 'mov_tongkang_01',
          reportId: 'rep_draft_test',
          fieldValues: {'draught_depan': '4.2', 'nama_mv': 'MV Pacific'},
          notes: 'Draft note 1',
          latitude: -6.101,
          longitude: 106.881,
        );

        // Save draft 2nd time (simulate user editing)
        await repository.saveReportDraft(
          sessionId: 'sess_01',
          checkpointId: 'chk_step_1',
          movementId: 'mov_tongkang_01',
          reportId: 'rep_draft_test',
          fieldValues: {'draught_depan': '4.5', 'nama_mv': 'MV Pacific Ocean'},
          notes: 'Draft note updated',
          latitude: -6.102,
          longitude: 106.882,
        );

        // Verify report row has latest values
        final rep = await db.reportsDao.getReportById('rep_draft_test');
        expect(rep?.notes, equals('Draft note updated'));
        expect(rep?.latitude, equals(-6.102));
        expect(rep?.longitude, equals(106.882));
        expect(rep?.isPendingSync, isTrue);

        // Verify field values upserted without duplicate rows
        final vals = await db.reportValuesDao.getValuesForReport(
          'rep_draft_test',
        );
        expect(vals.length, equals(2));
        final draughtVal = vals.firstWhere(
          (v) => v.fieldKey == 'draught_depan',
        );
        expect(draughtVal.fieldValue, equals('4.5'));

        // Verify Outbox Coalescing: exactly ONE pending outbox row for SAVE_REPORT_DRAFT
        final outboxList = await db.outboxOperationsDao.getPendingOperations();
        final draftOps = outboxList
            .where((o) => o.operationType == 'SAVE_REPORT_DRAFT')
            .toList();
        expect(draftOps.length, equals(1));

        final payload =
            jsonDecode(draftOps.first.payloadJson!) as Map<String, dynamic>;
        expect(payload['description'], equals('Draft note updated'));
        expect((payload['fields'] as Map)['draught_depan'], equals('4.5'));
      },
    );

    test(
      'savePhotoMetadata persists slot and retake coalesces UPLOAD_PHOTO outbox',
      () async {
        await db.reportsDao.insertReport(
          const ReportsTableCompanion(
            id: Value('rep_photo_test'),
            sessionCheckpointId: Value('chk_step_1'),
            movementId: Value('mov_tongkang_01'),
            status: Value('in_progress'),
          ),
        );

        // 1. Capture photo for slot 'foto_ciqp'
        await repository.savePhotoMetadata(
          sessionId: 'sess_01',
          checkpointId: 'chk_step_1',
          movementId: 'mov_tongkang_01',
          reportId: 'rep_photo_test',
          fieldKey: 'foto_ciqp',
          localFilePath: '/data/user/photos/ciqp_old.jpg',
          caption: 'First take',
        );

        final p1 = await db.reportPhotosDao.getPhotoBySlot(
          'rep_photo_test',
          'foto_ciqp',
        );
        expect(p1?.localFilePath, equals('/data/user/photos/ciqp_old.jpg'));
        expect(p1?.uploadStatus, equals('pending'));

        // Verify exactly 1 pending outbox row
        var pendingUploads =
            (await db.outboxOperationsDao.getPendingOperations())
                .where((o) => o.operationType == 'UPLOAD_PHOTO')
                .toList();
        expect(pendingUploads.length, equals(1));
        final initialIdempotencyKey = pendingUploads.first.idempotencyKey;
        final initialOutboxId = pendingUploads.first.id;

        // 2. Retake photo for same slot while upload is PENDING
        await repository.savePhotoMetadata(
          sessionId: 'sess_01',
          checkpointId: 'chk_step_1',
          movementId: 'mov_tongkang_01',
          reportId: 'rep_photo_test',
          fieldKey: 'foto_ciqp',
          localFilePath: '/data/user/photos/ciqp_retake.jpg',
          caption: 'Second retake',
        );

        final p2 = await db.reportPhotosDao.getPhotoBySlot(
          'rep_photo_test',
          'foto_ciqp',
        );
        expect(p2?.localFilePath, equals('/data/user/photos/ciqp_retake.jpg'));
        expect(p2?.caption, equals('Second retake'));

        // Verify only 1 active photo exists in DB for this slot
        final allPhotos = await db.reportPhotosDao.getPhotosForReport(
          'rep_photo_test',
        );
        expect(allPhotos.length, equals(1));

        // CRITICAL CHECK: Still exactly ONE pending upload operation (coalesced!)
        pendingUploads = (await db.outboxOperationsDao.getPendingOperations())
            .where((o) => o.operationType == 'UPLOAD_PHOTO')
            .toList();
        expect(pendingUploads.length, equals(1));
        expect(pendingUploads.first.id, equals(initialOutboxId));
        expect(
          pendingUploads.first.idempotencyKey,
          equals(initialIdempotencyKey),
        );
        expect(
          pendingUploads.first.filePath,
          equals('/data/user/photos/ciqp_retake.jpg'),
        );

        // 3. Simulate upload transitioning to IN_FLIGHT, then user retakes again
        await (db.update(
          db.outboxOperationsTable,
        )..where((t) => t.id.equals(initialOutboxId))).write(
          const OutboxOperationsTableCompanion(status: Value('IN_FLIGHT')),
        );

        await repository.savePhotoMetadata(
          sessionId: 'sess_01',
          checkpointId: 'chk_step_1',
          movementId: 'mov_tongkang_01',
          reportId: 'rep_photo_test',
          fieldKey: 'foto_ciqp',
          localFilePath: '/data/user/photos/ciqp_in_flight_retake.jpg',
          caption: 'Third retake after in-flight',
        );

        // Verify previous operation remains IN_FLIGHT
        final previousOp = await (db.select(
          db.outboxOperationsTable,
        )..where((t) => t.id.equals(initialOutboxId))).getSingle();
        expect(previousOp.status, equals('IN_FLIGHT'));

        // Verify a NEW PENDING operation was created for the newer photo
        pendingUploads = (await db.outboxOperationsDao.getPendingOperations())
            .where((o) => o.operationType == 'UPLOAD_PHOTO')
            .toList();
        expect(pendingUploads.length, equals(1));
        expect(pendingUploads.first.id, isNot(equals(initialOutboxId)));
        expect(
          pendingUploads.first.filePath,
          equals('/data/user/photos/ciqp_in_flight_retake.jpg'),
        );
      },
    );

    test(
      'Step 2 & Step 4 can create/save drafts for reused movements, both coexist, and getReportByCheckpointAndMovement returns exact report',
      () async {
        // Step 1: Save draft for M1
        await repository.saveReportDraft(
          sessionId: 'sess_01',
          checkpointId: 'chk_step_1',
          movementId: 'mov_tongkang_01',
          reportId: '', // Let repository generate/resolve reportId
          fieldValues: {'tahap_1_field': 'Val1'},
          notes: 'Notes Step 1',
        );

        // Step 2: Save draft for SAME M1 (where report did not exist prior)
        await repository.saveReportDraft(
          sessionId: 'sess_01',
          checkpointId: 'chk_step_2',
          movementId: 'mov_tongkang_01',
          reportId: '', // Should be created automatically by _saveDraftInternal
          fieldValues: {'tahap_2_field': 'Val2'},
          notes: 'Notes Step 2',
        );

        // Step 3: Save draft for M2
        await repository.saveReportDraft(
          sessionId: 'sess_01',
          checkpointId: 'chk_step_3',
          movementId: 'mov_truck_01',
          reportId: '',
          fieldValues: {'tahap_3_field': 'Val3'},
          notes: 'Notes Step 3',
        );

        // Step 4: Save draft for SAME M2 (where report did not exist prior)
        await repository.saveReportDraft(
          sessionId: 'sess_01',
          checkpointId: 'chk_step_4',
          movementId: 'mov_truck_01',
          reportId: '',
          fieldValues: {'tahap_4_field': 'Val4'},
          notes: 'Notes Step 4',
        );

        // Verify both reports for M1 coexist in DB
        final repStep1 = await repository.getReportByCheckpointAndMovement(
          'chk_step_1',
          'mov_tongkang_01',
        );
        final repStep2 = await repository.getReportByCheckpointAndMovement(
          'chk_step_2',
          'mov_tongkang_01',
        );

        expect(repStep1, isNotNull);
        expect(repStep2, isNotNull);
        expect(repStep1!.reportId, isNot(equals(repStep2!.reportId)));
        expect(repStep1.notes, equals('Notes Step 1'));
        expect(repStep2.notes, equals('Notes Step 2'));
        expect(repStep1.fieldValues['tahap_1_field'], equals('Val1'));
        expect(repStep2.fieldValues['tahap_2_field'], equals('Val2'));

        // Verify Step 4 report for M2 coexists with Step 3 report
        final repStep3 = await repository.getReportByCheckpointAndMovement(
          'chk_step_3',
          'mov_truck_01',
        );
        final repStep4 = await repository.getReportByCheckpointAndMovement(
          'chk_step_4',
          'mov_truck_01',
        );

        expect(repStep3, isNotNull);
        expect(repStep4, isNotNull);
        expect(repStep3!.reportId, isNot(equals(repStep4!.reportId)));
        expect(repStep3.notes, equals('Notes Step 3'));
        expect(repStep4.notes, equals('Notes Step 4'));

        // Verify repeated draft saves on Step 2 do NOT duplicate reports
        await repository.saveReportDraft(
          sessionId: 'sess_01',
          checkpointId: 'chk_step_2',
          movementId: 'mov_tongkang_01',
          reportId: repStep2.reportId!,
          fieldValues: {'tahap_2_field': 'Val2 Updated'},
          notes: 'Notes Step 2 Updated',
        );

        final allReportsStep2 =
            await (db.select(db.reportsTable)..where(
                  (t) =>
                      t.sessionCheckpointId.equals('chk_step_2') &
                      t.movementId.equals('mov_tongkang_01'),
                ))
                .get();
        expect(allReportsStep2.length, equals(1));
      },
    );

    test(
      'requestReportCompletion sets isPendingCompletion = true and does NOT falsely mark server status completed',
      () async {
        await db.reportsDao.insertReport(
          const ReportsTableCompanion(
            id: Value('rep_complete_test'),
            sessionCheckpointId: Value('chk_step_1'),
            movementId: Value('mov_tongkang_01'),
            status: Value('in_progress'),
          ),
        );

        await repository.requestReportCompletion(
          sessionId: 'sess_01',
          checkpointId: 'chk_step_1',
          movementId: 'mov_tongkang_01',
          reportId: 'rep_complete_test',
        );

        final rep = await db.reportsDao.getReportById('rep_complete_test');
        expect(rep?.isPendingCompletion, isTrue);
        // Critical check: Server status must NOT be falsely marked 'completed'
        expect(rep?.status, equals('in_progress'));

        // Check Outbox has COMPLETE_REPORT
        final outboxList = await db.outboxOperationsDao.getPendingOperations();
        final completeOp = outboxList.firstWhere(
          (o) => o.operationType == 'COMPLETE_REPORT',
        );
        expect(completeOp.entityId, equals('rep_complete_test'));
        expect(completeOp.httpMethod, equals('POST'));
        expect(
          completeOp.endpointPath,
          equals(
            '/api/v1/sessions/sess_01/checkpoints/chk_step_1/movements/mov_tongkang_01/report/complete',
          ),
        );
      },
    );

    test(
      'GAP 2 Regression: Session with no real cargo returns [] without fake SESSION-CARGO or DEFAULT-CARGO',
      () async {
        final items = await repository.getPackingListItems('sess_01');
        expect(items, isEmpty);
        expect(items, equals([]));
      },
    );

    test(
      'GAP 1 Regression: saveReportDraft persists moved_quantity to ReportsTable and updates MovementsTable',
      () async {
        await repository.saveReportDraft(
          sessionId: 'sess_01',
          checkpointId: 'chk_step_3',
          movementId: 'mov_truck_01',
          reportId: 'rep_truck_qty_test',
          fieldValues: {'quantity': '7.5'},
        );

        final report = await db.reportsDao.getReportById('rep_truck_qty_test');
        expect(report?.movedQuantity, equals(7.5));

        final movement = await db.movementsDao.getMovementById('mov_truck_01');
        expect(movement?.movedQuantity, equals(7.5));
      },
    );
  });
}
