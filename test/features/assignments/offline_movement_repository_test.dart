import 'dart:convert';
import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gtd_mobile_app/core/database/app_database.dart';
import 'package:gtd_mobile_app/features/assignments/data/repositories/offline_movement_repository.dart';

void main() {
  late AppDatabase db;
  late OfflineMovementRepository repository;

  setUp(() async {
    db = AppDatabase(
      NativeDatabase.memory(
        setup: (rawDb) => rawDb.execute('PRAGMA foreign_keys = ON;'),
      ),
    );
    repository = OfflineMovementRepository(db);

    // Seed session and 4 checkpoints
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
  });

  tearDown(() async {
    await db.close();
  });

  group('OfflineMovementRepository Tests', () {
    test(
      'Step 1: Tongkang creation preserves client ULID, creates Report, and enqueues CREATE_MOVEMENT outbox',
      () async {
        const clientProvidedUlid = '01JM1TONGKANG0000000000001';

        final movement = await repository.createMovement(
          id: clientProvidedUlid,
          sessionId: 'sess_01',
          checkpointId: 'chk_step_1',
          movementName: 'TB Semar / BG Antareja 01',
          movementType: 'TONGKANG',
          parentMovementId: null,
        );

        // Verify returned domain entity
        expect(movement.id, equals(clientProvidedUlid));
        expect(movement.originCheckpointId, equals('chk_step_1'));
        expect(movement.parentMovementId, isNull);
        expect(movement.movementName, equals('TB Semar / BG Antareja 01'));
        expect(movement.isPendingSync, isTrue);

        // Verify Report was created for this movement in Step 1
        final report = await db.reportsDao.getReportForCheckpointAndMovement(
          'chk_step_1',
          clientProvidedUlid,
        );
        expect(report, isNotNull);
        expect(report!.status, equals('in_progress'));

        // Verify Outbox Operation was created
        final outboxList = await db.outboxOperationsDao.getPendingOperations();
        expect(outboxList.length, equals(1));

        final outbox = outboxList.first;
        expect(outbox.operationType, equals('CREATE_MOVEMENT'));
        expect(outbox.entityType, equals('movement'));
        expect(outbox.entityId, equals(clientProvidedUlid));
        expect(
          outbox.endpointPath,
          equals('/api/v1/sessions/sess_01/checkpoints/chk_step_1/movements'),
        );
        expect(outbox.httpMethod, equals('POST'));

        final payload = jsonDecode(outbox.payloadJson!) as Map<String, dynamic>;
        expect(payload['id'], equals(clientProvidedUlid));
        expect(payload['movement_name'], equals('TB Semar / BG Antareja 01'));
        expect(payload['movement_type'], equals('TONGKANG'));
      },
    );

    test(
      'Step 2: Resolves Step 1 Tongkang movement without creating duplicate movement row',
      () async {
        const m1TongkangId = '01JM1TONGKANG0000000000001';

        // Create Step 1 Tongkang
        await repository.createMovement(
          id: m1TongkangId,
          sessionId: 'sess_01',
          checkpointId: 'chk_step_1',
          movementName: 'TB Semar / BG Antareja 01',
          movementType: 'TONGKANG',
        );

        // Step 2 query resolves Step 1 movements
        final step2Movements = await repository.getMovementsForCheckpoint(
          sessionId: 'sess_01',
          sequence: 2,
          checkpointId: 'chk_step_2',
        );

        expect(step2Movements.length, equals(1));
        expect(step2Movements.first.id, equals(m1TongkangId));
        expect(step2Movements.first.originCheckpointId, equals('chk_step_1'));

        // Verify total movements in DB is STILL exactly 1 (NO duplicate row!)
        final allMovements = await db.select(db.movementsTable).get();
        expect(allMovements.length, equals(1));
      },
    );

    test(
      'Step 3: Truck creation points parent_movement_id to Step 1 Tongkang',
      () async {
        const m1TongkangId = '01JM1TONGKANG0000000000001';
        const m2TruckId = '01JM2TRUCK00000000000000002';

        // 1. Create Step 1 Tongkang
        await repository.createMovement(
          id: m1TongkangId,
          sessionId: 'sess_01',
          checkpointId: 'chk_step_1',
          movementName: 'TB Semar / BG Antareja 01',
          movementType: 'TONGKANG',
        );

        // 2. Create Step 3 Truck with parent pointing to Tongkang
        final truck = await repository.createMovement(
          id: m2TruckId,
          sessionId: 'sess_01',
          checkpointId: 'chk_step_3',
          movementName: 'DT-8821-XYZ',
          movementType: 'TRUCK',
          parentMovementId: m1TongkangId,
        );

        expect(truck.id, equals(m2TruckId));
        expect(truck.originCheckpointId, equals('chk_step_3'));
        expect(truck.parentMovementId, equals(m1TongkangId));

        // 3. Step 4 query resolves Step 3 Truck
        final step4Movements = await repository.getMovementsForCheckpoint(
          sessionId: 'sess_01',
          sequence: 4,
          checkpointId: 'chk_step_4',
        );

        expect(step4Movements.length, equals(1));
        expect(step4Movements.first.id, equals(m2TruckId));
        expect(step4Movements.first.parentMovementId, equals(m1TongkangId));

        // Verify total movements in DB is exactly 2 (M1 Tongkang, M2 Truck)
        final allMovements = await db.select(db.movementsTable).get();
        expect(allMovements.length, equals(2));
      },
    );

    test(
      'updateMovementName atomically updates name and enqueues UPDATE_MOVEMENT outbox',
      () async {
        const m1 = '01JM1TONGKANG0000000000001';
        await repository.createMovement(
          id: m1,
          sessionId: 'sess_01',
          checkpointId: 'chk_step_1',
          movementName: 'Old Name',
          movementType: 'TONGKANG',
        );

        await repository.updateMovementName(
          sessionId: 'sess_01',
          movementId: m1,
          newName: 'New Corrected Name',
        );

        final updated = await db.movementsDao.getMovementById(m1);
        expect(updated?.movementName, equals('New Corrected Name'));

        // Check outbox has UPDATE_MOVEMENT
        final outboxList = await db.outboxOperationsDao.getPendingOperations();
        final updateOp = outboxList.firstWhere(
          (o) => o.operationType == 'UPDATE_MOVEMENT',
        );
        expect(updateOp.entityId, equals(m1));
        expect(updateOp.httpMethod, equals('PATCH'));
        expect(
          updateOp.endpointPath,
          equals('/api/v1/sessions/sess_01/movements/$m1'),
        );

        final payload =
            jsonDecode(updateOp.payloadJson!) as Map<String, dynamic>;
        expect(payload['movement_name'], equals('New Corrected Name'));
      },
    );
  });
}
