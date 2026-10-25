import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gtd_mobile_app/core/database/app_database.dart';
import 'package:gtd_mobile_app/features/assignments/data/repositories/offline_movement_repository.dart';

void main() {
  late AppDatabase db;

  setUp(() async {
    db = AppDatabase(
      NativeDatabase.memory(
        setup: (rawDb) => rawDb.execute('PRAGMA foreign_keys = ON;'),
      ),
    );

    // Seed session and checkpoint
    await db.shippingSessionsDao.insertSession(
      const ShippingSessionsTableCompanion(
        id: Value('sess_tx'),
        assignmentNo: Value('ASN-TX'),
        cargoName: Value('Batu Bara'),
        totalQuantity: Value(1000.0),
        unit: Value('MT'),
        status: Value('in_progress'),
        customerName: Value('PT Test'),
      ),
    );

    await db.sessionCheckpointsDao.insertCheckpoint(
      const SessionCheckpointsTableCompanion(
        id: Value('chk_tx'),
        shippingSessionId: Value('sess_tx'),
        sequence: Value(1),
        name: Value('Step 1'),
        status: Value('in_progress'),
        templateSnapshot: Value('{}'),
      ),
    );
  });

  tearDown(() async {
    await db.close();
  });

  group('Transaction Rollback Verification Tests', () {
    test(
      'If outbox operation insertion fails, movement and report creations are rolled back',
      () async {
        // Intentionally cause failure in the transaction by violating foreign key or duplicate key in outbox
        try {
          await db.transaction(() async {
            // 1. Insert movement
            await db.movementsDao.insertMovement(
              const MovementsTableCompanion(
                id: Value('mov_rollback_test'),
                originCheckpointId: Value('chk_tx'),
                movementName: Value('TB Failed'),
                movementType: Value('TONGKANG'),
                status: Value('in_progress'),
              ),
            );

            // 2. Insert report
            await db.reportsDao.insertReport(
              const ReportsTableCompanion(
                id: Value('rep_rollback_test'),
                sessionCheckpointId: Value('chk_tx'),
                movementId: Value('mov_rollback_test'),
                status: Value('in_progress'),
              ),
            );

            // 3. Deliberately fail by throwing exception or violating non-null constraint
            throw Exception('Simulated outbox persistence failure');
          });
        } catch (e) {
          expect(
            e.toString(),
            contains('Simulated outbox persistence failure'),
          );
        }

        // Verify that neither movement nor report was committed to SQLite!
        final movement = await db.movementsDao.getMovementById(
          'mov_rollback_test',
        );
        expect(movement, isNull);

        final report = await db.reportsDao.getReportById('rep_rollback_test');
        expect(report, isNull);
      },
    );

    test(
      'If movement creation fails due to foreign key, entire transaction aborts',
      () async {
        try {
          await db.transaction(() async {
            await db.movementsDao.insertMovement(
              const MovementsTableCompanion(
                id: Value('mov_invalid_fk'),
                originCheckpointId: Value(
                  'chk_non_existent',
                ), // Violates foreign key
                movementName: Value('TB FK Fail'),
                movementType: Value('TONGKANG'),
                status: Value('in_progress'),
              ),
            );
          });
        } catch (e) {
          expect(e, isNotNull);
        }

        final movement = await db.movementsDao.getMovementById(
          'mov_invalid_fk',
        );
        expect(movement, isNull);
      },
    );

    test(
      'OfflineMovementRepository.createMovement rolls back movement, report, and outbox when outbox insertion fails',
      () async {
        final movementRepository = OfflineMovementRepository(db);

        // Install a temporary SQLite trigger to simulate outbox failure during repository execution
        await db.customStatement('''
        CREATE TRIGGER simulate_outbox_failure
        BEFORE INSERT ON outbox_operations
        WHEN NEW.operation_type = 'CREATE_MOVEMENT' AND NEW.entity_id = '01JM_ROLLBACK_REPO_TEST'
        BEGIN
          SELECT RAISE(ABORT, 'Simulated Outbox Failure inside repository transaction');
        END;
      ''');

        expect(
          () => movementRepository.createMovement(
            id: '01JM_ROLLBACK_REPO_TEST',
            sessionId: 'sess_tx',
            checkpointId: 'chk_tx',
            movementName: 'TB Rollback Repo Test',
            movementType: 'TONGKANG',
          ),
          throwsA(isA<SqliteException>()),
        );

        // 1. Verify entity mutation was completely rolled back
        final movement = await db.movementsDao.getMovementById(
          '01JM_ROLLBACK_REPO_TEST',
        );
        expect(movement, isNull);

        // 2. Verify related report creation was completely rolled back
        final report = await db.reportsDao.getReportForCheckpointAndMovement(
          'chk_tx',
          '01JM_ROLLBACK_REPO_TEST',
        );
        expect(report, isNull);

        // 3. Verify outbox operation was completely rolled back
        final outboxList = await db.outboxOperationsDao.getPendingOperations();
        expect(
          outboxList.where((o) => o.entityId == '01JM_ROLLBACK_REPO_TEST'),
          isEmpty,
        );

        // 4. Clean up trigger
        await db.customStatement('DROP TRIGGER simulate_outbox_failure;');
      },
    );
  });
}
