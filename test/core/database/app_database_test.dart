import 'dart:convert';
import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gtd_mobile_app/core/database/app_database.dart';

void main() {
  late AppDatabase db;

  setUp(() {
    db = AppDatabase(
      NativeDatabase.memory(
        setup: (rawDb) {
          rawDb.execute('PRAGMA foreign_keys = ON;');
        },
      ),
    );
  });

  tearDown(() async {
    await db.close();
  });

  group('Phase 5K.3: Drift Local Database & Schema Tests', () {
    test(
      '1 & 2: Database opens successfully and schema initializes at version 8',
      () async {
        expect(db.schemaVersion, equals(8));
        final sessions = await db.shippingSessionsDao.getAllSessions();
        expect(sessions, isEmpty);
      },
    );

    test('3 & 4: Foreign keys are enforced (Session -> Checkpoint)', () async {
      // 1. Attempting to insert a checkpoint with non-existent session must fail
      expect(
        () => db.sessionCheckpointsDao.insertCheckpoint(
          const SessionCheckpointsTableCompanion(
            id: Value('chk_invalid'),
            shippingSessionId: Value('non_existent_session'),
            sequence: Value(1),
            name: Value('Step 1'),
            status: Value('in_progress'),
            templateSnapshot: Value('{}'),
          ),
        ),
        throwsA(isA<SqliteException>()),
      );

      // 2. Insert parent session first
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

      // 3. Now inserting checkpoint must succeed
      await db.sessionCheckpointsDao.insertCheckpoint(
        const SessionCheckpointsTableCompanion(
          id: Value('chk_01'),
          shippingSessionId: Value('sess_01'),
          sequence: Value(1),
          name: Value('Loading Port'),
          status: Value('in_progress'),
          templateSnapshot: Value('{"fields": []}'),
        ),
      );

      final chk = await db.sessionCheckpointsDao.getCheckpointById('chk_01');
      expect(chk, isNotNull);
      expect(chk!.shippingSessionId, equals('sess_01'));
    });

    test(
      '5 & 6: Movement -> origin_checkpoint and parent_movement work',
      () async {
        // Setup session and checkpoints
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

        await db.sessionCheckpointsDao.insertCheckpoint(
          const SessionCheckpointsTableCompanion(
            id: Value('step_1_id'),
            shippingSessionId: Value('sess_01'),
            sequence: Value(1),
            name: Value('Step 1: Muat Tongkang'),
            status: Value('completed'),
            templateSnapshot: Value('{}'),
          ),
        );

        await db.sessionCheckpointsDao.insertCheckpoint(
          const SessionCheckpointsTableCompanion(
            id: Value('step_3_id'),
            shippingSessionId: Value('sess_01'),
            sequence: Value(3),
            name: Value('Step 3: Muat Truck'),
            status: Value('in_progress'),
            templateSnapshot: Value('{}'),
          ),
        );

        // Step 1: Create Tongkang (Movement M1)
        const tongkangId = '01JABCD0000000000000000001';
        await db.movementsDao.insertMovement(
          const MovementsTableCompanion(
            id: Value(tongkangId),
            originCheckpointId: Value('step_1_id'),
            movementName: Value('TB Semar / BG Antareja 01'),
            movementType: Value('TONGKANG'),
            sequence: Value(1),
            status: Value('in_progress'),
          ),
        );

        final m1 = await db.movementsDao.getMovementById(tongkangId);
        expect(m1, isNotNull);
        expect(m1!.id, equals(tongkangId));
        expect(m1.originCheckpointId, equals('step_1_id'));
        expect(m1.parentMovementId, isNull);

        // Step 3: Create Truck (Movement M2) referencing M1 Tongkang as parent
        const truckId = '01JABCD0000000000000000002';
        await db.movementsDao.insertMovement(
          const MovementsTableCompanion(
            id: Value(truckId),
            originCheckpointId: Value('step_3_id'),
            parentMovementId: Value(tongkangId),
            movementName: Value('DT-8821-XYZ'),
            movementType: Value('TRUCK'),
            sequence: Value(1),
            status: Value('in_progress'),
          ),
        );

        final m2 = await db.movementsDao.getMovementById(truckId);
        expect(m2, isNotNull);
        expect(m2!.id, equals(truckId));
        expect(m2.originCheckpointId, equals('step_3_id'));
        expect(m2.parentMovementId, equals(tongkangId));
      },
    );

    test(
      '7, 8 & 15: CRITICAL MANDATORY TEST - Same Movement referenced across checkpoints (Step 1/2 and Step 3/4)',
      () async {
        // Create session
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

        // Create 4 Checkpoints
        for (int i = 1; i <= 4; i++) {
          await db.sessionCheckpointsDao.insertCheckpoint(
            SessionCheckpointsTableCompanion(
              id: Value('chk_step_$i'),
              shippingSessionId: const Value('sess_01'),
              sequence: Value(i),
              name: Value('Step $i'),
              status: const Value('in_progress'),
              templateSnapshot: const Value('{"fields": []}'),
            ),
          );
        }

        // Step 1: Tongkang Movement M1
        const m1TongkangId = '01JTONGKANG0000000000000001';
        await db.movementsDao.insertMovement(
          const MovementsTableCompanion(
            id: Value(m1TongkangId),
            originCheckpointId: Value('chk_step_1'),
            movementName: Value('TB Bima / BG Arjuna'),
            movementType: Value('TONGKANG'),
            status: Value('in_progress'),
          ),
        );

        // Step 1 Report for M1
        await db.reportsDao.insertReport(
          const ReportsTableCompanion(
            id: Value('rep_step1_m1'),
            sessionCheckpointId: Value('chk_step_1'),
            movementId: Value(m1TongkangId),
            status: Value('completed'),
          ),
        );

        // Step 2 Report for EXACT SAME M1 (NO new movement created)
        await db.reportsDao.insertReport(
          const ReportsTableCompanion(
            id: Value('rep_step2_m1'),
            sessionCheckpointId: Value('chk_step_2'),
            movementId: Value(m1TongkangId),
            status: Value('in_progress'),
          ),
        );

        // Step 3: Truck Movement M2 referencing M1 Tongkang
        const m2TruckId = '01JTRUCK00000000000000000002';
        await db.movementsDao.insertMovement(
          const MovementsTableCompanion(
            id: Value(m2TruckId),
            originCheckpointId: Value('chk_step_3'),
            parentMovementId: Value(m1TongkangId),
            movementName: Value('DT-1001'),
            movementType: Value('TRUCK'),
            status: Value('in_progress'),
          ),
        );

        // Step 3 Report for M2
        await db.reportsDao.insertReport(
          const ReportsTableCompanion(
            id: Value('rep_step3_m2'),
            sessionCheckpointId: Value('chk_step_3'),
            movementId: Value(m2TruckId),
            status: Value('completed'),
          ),
        );

        // Step 4 Report for EXACT SAME M2 (NO new movement created)
        await db.reportsDao.insertReport(
          const ReportsTableCompanion(
            id: Value('rep_step4_m2'),
            sessionCheckpointId: Value('chk_step_4'),
            movementId: Value(m2TruckId),
            status: Value('in_progress'),
          ),
        );

        // Verify that all 4 reports exist simultaneously
        final repStep1 = await db.reportsDao.getReportForCheckpointAndMovement(
          'chk_step_1',
          m1TongkangId,
        );
        final repStep2 = await db.reportsDao.getReportForCheckpointAndMovement(
          'chk_step_2',
          m1TongkangId,
        );
        final repStep3 = await db.reportsDao.getReportForCheckpointAndMovement(
          'chk_step_3',
          m2TruckId,
        );
        final repStep4 = await db.reportsDao.getReportForCheckpointAndMovement(
          'chk_step_4',
          m2TruckId,
        );

        expect(repStep1, isNotNull);
        expect(repStep2, isNotNull);
        expect(repStep3, isNotNull);
        expect(repStep4, isNotNull);
        expect(repStep1!.id, equals('rep_step1_m1'));
        expect(repStep2!.id, equals('rep_step2_m1'));
        expect(repStep3!.id, equals('rep_step3_m2'));
        expect(repStep4!.id, equals('rep_step4_m2'));

        // Verify movement rows were NOT duplicated
        final allMovements = await db.select(db.movementsTable).get();
        expect(allMovements.length, equals(2)); // Only M1 and M2
      },
    );

    test(
      '9: UNIQUE(session_checkpoint_id, movement_id) on reports works and rejects duplicate in same step',
      () async {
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

        await db.sessionCheckpointsDao.insertCheckpoint(
          const SessionCheckpointsTableCompanion(
            id: Value('chk_step_1'),
            shippingSessionId: Value('sess_01'),
            sequence: Value(1),
            name: Value('Step 1'),
            status: Value('in_progress'),
            templateSnapshot: Value('{}'),
          ),
        );

        const m1 = '01JM10000000000000000000001';
        await db.movementsDao.insertMovement(
          const MovementsTableCompanion(
            id: Value(m1),
            originCheckpointId: Value('chk_step_1'),
            movementName: Value('Tongkang 1'),
            movementType: Value('TONGKANG'),
            status: Value('in_progress'),
          ),
        );

        await db.reportsDao.insertReport(
          const ReportsTableCompanion(
            id: Value('rep_01'),
            sessionCheckpointId: Value('chk_step_1'),
            movementId: Value(m1),
            status: Value('in_progress'),
          ),
        );

        // Attempting to insert a second report for the same (checkpoint, movement) must violate UNIQUE
        expect(
          () => db.reportsDao.insertReport(
            const ReportsTableCompanion(
              id: Value('rep_02_duplicate'),
              sessionCheckpointId: Value('chk_step_1'),
              movementId: Value(m1),
              status: Value('in_progress'),
            ),
          ),
          throwsA(isA<SqliteException>()),
        );
      },
    );

    test('10: UNIQUE(report_id, field_key) on report_values works', () async {
      // Setup report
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
      await db.sessionCheckpointsDao.insertCheckpoint(
        const SessionCheckpointsTableCompanion(
          id: Value('chk_01'),
          shippingSessionId: Value('sess_01'),
          sequence: Value(1),
          name: Value('Step 1'),
          status: Value('in_progress'),
          templateSnapshot: Value('{}'),
        ),
      );
      await db.movementsDao.insertMovement(
        const MovementsTableCompanion(
          id: Value('mov_01'),
          originCheckpointId: Value('chk_01'),
          movementName: Value('Tongkang 1'),
          movementType: Value('TONGKANG'),
          status: Value('in_progress'),
        ),
      );
      await db.reportsDao.insertReport(
        const ReportsTableCompanion(
          id: Value('rep_01'),
          sessionCheckpointId: Value('chk_01'),
          movementId: Value('mov_01'),
          status: Value('in_progress'),
        ),
      );

      // Insert first value
      await db.reportValuesDao.upsertValue(
        const ReportValuesTableCompanion(
          reportId: Value('rep_01'),
          fieldKey: Value('draught_depan'),
          fieldValue: Value('4.5'),
        ),
      );

      final val1 = await db.reportValuesDao.getValue('rep_01', 'draught_depan');
      expect(val1?.fieldValue, equals('4.5'));

      // Upsert update should replace value cleanly without creating duplicate row
      await db.reportValuesDao.upsertValue(
        const ReportValuesTableCompanion(
          reportId: Value('rep_01'),
          fieldKey: Value('draught_depan'),
          fieldValue: Value('4.8'),
        ),
      );

      final val2 = await db.reportValuesDao.getValue('rep_01', 'draught_depan');
      expect(val2?.fieldValue, equals('4.8'));

      final allVals = await db.reportValuesDao.getValuesForReport('rep_01');
      expect(allVals.length, equals(1));
    });

    test(
      '11: Multi-photo collection on report_photos supports multiple photos per slot and per-photo mutation',
      () async {
        // Setup report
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
        await db.sessionCheckpointsDao.insertCheckpoint(
          const SessionCheckpointsTableCompanion(
            id: Value('chk_01'),
            shippingSessionId: Value('sess_01'),
            sequence: Value(1),
            name: Value('Step 1'),
            status: Value('in_progress'),
            templateSnapshot: Value('{}'),
          ),
        );
        await db.movementsDao.insertMovement(
          const MovementsTableCompanion(
            id: Value('mov_01'),
            originCheckpointId: Value('chk_01'),
            movementName: Value('Tongkang 1'),
            movementType: Value('TONGKANG'),
            status: Value('in_progress'),
          ),
        );
        await db.reportsDao.insertReport(
          const ReportsTableCompanion(
            id: Value('rep_01'),
            sessionCheckpointId: Value('chk_01'),
            movementId: Value('mov_01'),
            status: Value('in_progress'),
          ),
        );

        // Insert first photo for slot 'foto_draught'
        await db.reportPhotosDao.upsertPhoto(
          const ReportPhotosTableCompanion(
            id: Value('pho_01'),
            reportId: Value('rep_01'),
            fieldKey: Value('foto_draught'),
            localFilePath: Value('/data/photo1.jpg'),
            uploadStatus: Value('pending'),
          ),
        );

        final p1 = await db.reportPhotosDao.getPhotoBySlot(
          'rep_01',
          'foto_draught',
        );
        expect(p1?.localFilePath, equals('/data/photo1.jpg'));

        // Insert second photo for the same slot -> multi-photo collection stores both
        await db.reportPhotosDao.upsertPhoto(
          const ReportPhotosTableCompanion(
            id: Value('pho_02'),
            reportId: Value('rep_01'),
            fieldKey: Value('foto_draught'),
            localFilePath: Value('/data/photo2.jpg'),
            uploadStatus: Value('pending'),
          ),
        );

        final slotPhotos = await db.reportPhotosDao.getPhotosBySlot(
          'rep_01',
          'foto_draught',
        );
        expect(slotPhotos.length, equals(2));
        expect(slotPhotos.map((p) => p.id), containsAll(['pho_01', 'pho_02']));

        // Updating a specific photo by its unique ID modifies that entry in place
        await db.reportPhotosDao.upsertPhoto(
          const ReportPhotosTableCompanion(
            id: Value('pho_01'),
            reportId: Value('rep_01'),
            fieldKey: Value('foto_draught'),
            localFilePath: Value('/data/photo1_updated.jpg'),
            uploadStatus: Value('uploaded'),
          ),
        );

        final updatedPhotos = await db.reportPhotosDao.getPhotosBySlot(
          'rep_01',
          'foto_draught',
        );
        expect(updatedPhotos.length, equals(2));
        final updatedP1 = updatedPhotos.firstWhere((p) => p.id == 'pho_01');
        expect(updatedP1.localFilePath, equals('/data/photo1_updated.jpg'));
        expect(updatedP1.uploadStatus, equals('uploaded'));

        // Deleting a single photo by ID preserves other photos in the slot
        await db.reportPhotosDao.deletePhotoById('pho_01');
        final remainingPhotos = await db.reportPhotosDao.getPhotosBySlot(
          'rep_01',
          'foto_draught',
        );
        expect(remainingPhotos.length, equals(1));
        expect(remainingPhotos.first.id, equals('pho_02'));
      },
    );

    test('12: UNIQUE(idempotency_key) works on outbox_operations', () async {
      await db.outboxOperationsDao.insertOperation(
        const OutboxOperationsTableCompanion(
          id: Value('out_01'),
          operationType: Value('CREATE_MOVEMENT'),
          entityType: Value('movement'),
          entityId: Value('01JM123'),
          endpointPath: Value('/sessions/s1/checkpoints/c1/movements'),
          httpMethod: Value('POST'),
          idempotencyKey: Value('idem_key_unique_123'),
          status: Value('PENDING'),
          createdAt: Value('2026-09-03T10:00:00Z'),
          updatedAt: Value('2026-09-03T10:00:00Z'),
        ),
      );

      // Inserting duplicate idempotency_key must throw
      expect(
        () => db.outboxOperationsDao.insertOperation(
          const OutboxOperationsTableCompanion(
            id: Value('out_02'),
            operationType: Value('UPDATE_MOVEMENT'),
            entityType: Value('movement'),
            entityId: Value('01JM123'),
            endpointPath: Value('/movements/01JM123'),
            httpMethod: Value('PATCH'),
            idempotencyKey: Value('idem_key_unique_123'),
            status: Value('PENDING'),
            createdAt: Value('2026-09-03T10:01:00Z'),
            updatedAt: Value('2026-09-03T10:01:00Z'),
          ),
        ),
        throwsA(isA<SqliteException>()),
      );
    });

    test('13: Outbox dependency references another outbox operation', () async {
      // Op 1: CREATE_MOVEMENT
      await db.outboxOperationsDao.insertOperation(
        const OutboxOperationsTableCompanion(
          id: Value('op_create_mov'),
          operationType: Value('CREATE_MOVEMENT'),
          entityType: Value('movement'),
          entityId: Value('mov_01'),
          endpointPath: Value('/sessions/s1/checkpoints/c1/movements'),
          httpMethod: Value('POST'),
          idempotencyKey: Value('key_01'),
          status: Value('PENDING'),
          createdAt: Value('2026-09-03T10:00:00Z'),
          updatedAt: Value('2026-09-03T10:00:00Z'),
        ),
      );

      // Op 2: COMPLETE_REPORT dependent on Op 1
      await db.outboxOperationsDao.insertOperation(
        const OutboxOperationsTableCompanion(
          id: Value('op_complete_rep'),
          operationType: Value('COMPLETE_REPORT'),
          entityType: Value('report'),
          entityId: Value('rep_01'),
          endpointPath: Value(
            '/sessions/s1/checkpoints/c1/reports/rep_01/complete',
          ),
          httpMethod: Value('POST'),
          idempotencyKey: Value('key_02'),
          dependencyId: Value('op_create_mov'),
          status: Value('BLOCKED'),
          createdAt: Value('2026-09-03T10:05:00Z'),
          updatedAt: Value('2026-09-03T10:05:00Z'),
        ),
      );

      final op2 = await db.outboxOperationsDao.getOperationById(
        'op_complete_rep',
      );
      expect(op2?.dependencyId, equals('op_create_mov'));
    });

    test('14: Database transaction rollback works atomicity test', () async {
      // Insert session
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

      // Execute a transaction where child insertion intentionally fails
      try {
        await db.transaction(() async {
          // Parent: Insert checkpoint
          await db.sessionCheckpointsDao.insertCheckpoint(
            const SessionCheckpointsTableCompanion(
              id: Value('chk_atomic_test'),
              shippingSessionId: Value('sess_01'),
              sequence: Value(1),
              name: Value('Atomic Checkpoint'),
              status: Value('in_progress'),
              templateSnapshot: Value('{}'),
            ),
          );

          // Child: Intentionally insert movement with non-existent foreign key to trigger rollback
          await db.movementsDao.insertMovement(
            const MovementsTableCompanion(
              id: Value('mov_fail'),
              originCheckpointId: Value(
                'non_existent_chk_id',
              ), // Will fail FK constraint!
              movementName: Value('Should Fail'),
              movementType: Value('TONGKANG'),
              status: Value('in_progress'),
            ),
          );
        });
      } catch (_) {
        // Expected transaction failure
      }

      // Verify parent checkpoint was ROLLED BACK completely
      final chk = await db.sessionCheckpointsDao.getCheckpointById(
        'chk_atomic_test',
      );
      expect(chk, isNull);
    });

    test(
      '15: Template snapshot is persisted as JSON text and parsed faithfully',
      () async {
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

        final snapshotMap = {
          'template_name': 'Muat Tongkang Template',
          'fields': [
            {
              'field_key': 'nama_mv',
              'label': 'Nama Mother Vessel',
              'required': true,
            },
            {
              'field_key': 'draught_depan',
              'label': 'Draught Depan',
              'required': false,
            },
          ],
          'photo_slots': [
            {
              'field_key': 'foto_ciqp',
              'label': 'Foto CIQP Approval',
              'required': true,
            },
          ],
        };
        final snapshotJson = jsonEncode(snapshotMap);

        await db.sessionCheckpointsDao.insertCheckpoint(
          SessionCheckpointsTableCompanion(
            id: const Value('chk_snap_01'),
            shippingSessionId: const Value('sess_01'),
            sequence: const Value(1),
            name: const Value('Step 1'),
            status: const Value('in_progress'),
            templateSnapshot: Value(snapshotJson),
          ),
        );

        final chk = await db.sessionCheckpointsDao.getCheckpointById(
          'chk_snap_01',
        );
        expect(chk?.templateSnapshot, equals(snapshotJson));

        final decoded =
            jsonDecode(chk!.templateSnapshot) as Map<String, dynamic>;
        expect(decoded['template_name'], equals('Muat Tongkang Template'));
        expect((decoded['fields'] as List).length, equals(2));
        expect((decoded['photo_slots'] as List).length, equals(1));
      },
    );

    test('16: Boolean sync flags persist correctly', () async {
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
      await db.sessionCheckpointsDao.insertCheckpoint(
        const SessionCheckpointsTableCompanion(
          id: Value('chk_01'),
          shippingSessionId: Value('sess_01'),
          sequence: Value(1),
          name: Value('Step 1'),
          status: Value('in_progress'),
          templateSnapshot: Value('{}'),
          isPendingCompletion: Value(true),
        ),
      );

      final chk = await db.sessionCheckpointsDao.getCheckpointById('chk_01');
      expect(chk?.isPendingCompletion, isTrue);

      await db.sessionCheckpointsDao.setPendingCompletion('chk_01', false);
      final chkUpdated = await db.sessionCheckpointsDao.getCheckpointById(
        'chk_01',
      );
      expect(chkUpdated?.isPendingCompletion, isFalse);
    });

    test(
      '17: Movement client ULID remains unchanged after persistence',
      () async {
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
        await db.sessionCheckpointsDao.insertCheckpoint(
          const SessionCheckpointsTableCompanion(
            id: Value('chk_01'),
            shippingSessionId: Value('sess_01'),
            sequence: Value(1),
            name: Value('Step 1'),
            status: Value('in_progress'),
            templateSnapshot: Value('{}'),
          ),
        );

        const clientGeneratedUlid = '01JMA38DF89218392817281920';
        await db.movementsDao.insertMovement(
          const MovementsTableCompanion(
            id: Value(clientGeneratedUlid),
            originCheckpointId: Value('chk_01'),
            movementName: Value('Tongkang Alpha'),
            movementType: Value('TONGKANG'),
            status: Value('in_progress'),
            isPendingSync: Value(true),
          ),
        );

        final storedMov = await db.movementsDao.getMovementById(
          clientGeneratedUlid,
        );
        expect(storedMov?.id, equals(clientGeneratedUlid));
        expect(storedMov?.isPendingSync, isTrue);
      },
    );

    test(
      '18: SQLite schema migration from version 5 to 6 preserves existing data and adds version column with default 1',
      () async {
        // Setup raw in-memory SQLite database simulating schema version 5
        final rawDb = NativeDatabase.memory(
          setup: (raw) {
            raw.execute('PRAGMA foreign_keys = OFF;');
            raw.execute('PRAGMA user_version = 5;');
            // Create reports table without version column (schema v5)
            raw.execute('''
              CREATE TABLE IF NOT EXISTS reports (
                id TEXT NOT NULL PRIMARY KEY,
                session_checkpoint_id TEXT NOT NULL,
                movement_id TEXT NOT NULL,
                status TEXT NOT NULL,
                latitude REAL,
                longitude REAL,
                moved_quantity REAL,
                notes TEXT,
                event_at TEXT,
                is_pending_sync INTEGER NOT NULL DEFAULT 0,
                is_pending_completion INTEGER NOT NULL DEFAULT 0,
                synced_at TEXT
              );
            ''');
            // Insert a report row in version 5
            raw.execute('''
              INSERT INTO reports (
                id, session_checkpoint_id, movement_id, status, is_pending_sync, is_pending_completion
              ) VALUES (
                'rep_v5_legacy', 'chk_01', 'mov_01', 'in_progress', 0, 0
              );
            ''');
          },
        );

        // Open database using AppDatabase which has schemaVersion 8
        final upgradedDb = AppDatabase(rawDb);

        // Accessing the table triggers migration execution
        final reports = await upgradedDb.select(upgradedDb.reportsTable).get();
        expect(upgradedDb.schemaVersion, equals(8));
        expect(reports.length, equals(1));

        final legacyReport = reports.first;
        expect(legacyReport.id, equals('rep_v5_legacy'));
        expect(legacyReport.version, equals(1)); // Default value 1 applied by migration
        expect(legacyReport.scope, equals('MOVEMENT')); // Default scope MOVEMENT applied

        // Update version and verify persistence
        await (upgradedDb.update(upgradedDb.reportsTable)
              ..where((t) => t.id.equals('rep_v5_legacy')))
            .write(const ReportsTableCompanion(version: Value(2)));
        final updatedReport = await upgradedDb.reportsDao.getReportById('rep_v5_legacy');
        expect(updatedReport?.version, equals(2));

        await upgradedDb.close();
      },
    );

    test(
      '19: Checkpoint-level general report allows null movement_id and scope CHECKPOINT',
      () async {
        await db.shippingSessionsDao.insertSession(
          const ShippingSessionsTableCompanion(
            id: Value('sess_gen_01'),
            assignmentNo: Value('ASN-GEN-001'),
            cargoName: Value('Muatan Test'),
            totalQuantity: Value(1000.0),
            unit: Value('MT'),
            status: Value('in_progress'),
            customerName: Value('PT Test'),
          ),
        );

        await db.sessionCheckpointsDao.insertCheckpoint(
          const SessionCheckpointsTableCompanion(
            id: Value('chk_gen_01'),
            shippingSessionId: Value('sess_gen_01'),
            sequence: Value(1),
            name: Value('Step 1'),
            status: Value('in_progress'),
            templateSnapshot: Value('{}'),
          ),
        );

        // Insert checkpoint-scoped general report with movementId = NULL
        await db.reportsDao.insertReport(
          const ReportsTableCompanion(
            id: Value('REP-chk_gen_01-GENERAL'),
            sessionCheckpointId: Value('chk_gen_01'),
            movementId: Value(null),
            scope: Value('CHECKPOINT'),
            status: Value('in_progress'),
          ),
        );

        final generalReport =
            await db.reportsDao.getGeneralReportForCheckpoint('chk_gen_01');
        expect(generalReport, isNotNull);
        expect(generalReport!.id, equals('REP-chk_gen_01-GENERAL'));
        expect(generalReport.movementId, isNull);
        expect(generalReport.scope, equals('CHECKPOINT'));
      },
    );
  });
}
