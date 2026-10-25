import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gtd_mobile_app/core/database/app_database.dart';
import 'package:gtd_mobile_app/features/assignments/data/repositories/offline_assignment_repository.dart';

void main() {
  late AppDatabase db;
  late OfflineAssignmentRepository repository;

  setUp(() {
    db = AppDatabase(
      NativeDatabase.memory(
        setup: (rawDb) => rawDb.execute('PRAGMA foreign_keys = ON;'),
      ),
    );
    repository = OfflineAssignmentRepository(db);
  });

  tearDown(() async {
    await db.close();
  });

  group('OfflineAssignmentRepository Tests', () {
    test(
      'Reads sessions and checkpoints from Drift and maps to domain Assignment',
      () async {
        // 1. Insert session
        await db.shippingSessionsDao.insertSession(
          const ShippingSessionsTableCompanion(
            id: Value('sess_01'),
            assignmentNo: Value('ASN-2026-001'),
            cargoName: Value('Batubara Kalori Tinggi'),
            totalQuantity: Value(52000.0),
            unit: Value('MT'),
            status: Value('in_progress'),
            customerName: Value('PT Jawa Power'),
          ),
        );

        // 2. Insert checkpoints
        await db.sessionCheckpointsDao.insertCheckpoint(
          const SessionCheckpointsTableCompanion(
            id: Value('chk_01'),
            shippingSessionId: Value('sess_01'),
            sequence: Value(1),
            name: Value('Muat Tongkang'),
            status: Value('completed'),
            templateSnapshot: Value('{}'),
          ),
        );

        await db.sessionCheckpointsDao.insertCheckpoint(
          const SessionCheckpointsTableCompanion(
            id: Value('chk_02'),
            shippingSessionId: Value('sess_01'),
            sequence: Value(2),
            name: Value('Tiba di Muara'),
            status: Value('in_progress'),
            templateSnapshot: Value('{}'),
            isPendingCompletion: Value(true),
          ),
        );

        // 3. Query through repository
        final assignments = await repository.getAssignments();
        expect(assignments.length, equals(1));

        final asg = assignments.first;
        expect(asg.id, equals('sess_01'));
        expect(asg.assignmentNumber, equals('ASN-2026-001'));
        expect(asg.customerName, equals('PT Jawa Power'));
        expect(asg.totalQuantity, equals(52000.0));
        expect(asg.unit, equals('MT'));
        expect(asg.activities.length, equals(2));

        final act1 = asg.activities[0];
        expect(act1.checkpointId, equals('chk_01'));
        expect(act1.checkpointSequence, equals(1));
        expect(act1.type, equals('tongkang'));
        expect(act1.status, equals('completed'));
        expect(act1.canReport, isFalse);

        final act2 = asg.activities[1];
        expect(act2.checkpointId, equals('chk_02'));
        expect(act2.checkpointSequence, equals(2));
        expect(act2.status, equals('in_progress'));
        expect(act2.canReport, isTrue);
        expect(act2.isPendingCompletion, isTrue);
      },
    );

    test('getAssignmentById returns matching assignment', () async {
      await db.shippingSessionsDao.insertSession(
        const ShippingSessionsTableCompanion(
          id: Value('sess_target'),
          assignmentNo: Value('ASN-TARGET'),
          cargoName: Value('Nikel'),
          totalQuantity: Value(12000.0),
          unit: Value('MT'),
          status: Value('pending'),
          customerName: Value('PT Smelter Jaya'),
        ),
      );

      final asg = await repository.getAssignmentById('sess_target');
      expect(asg.id, equals('sess_target'));
      expect(asg.assignmentNumber, equals('ASN-TARGET'));
      expect(asg.cargoName, equals('Nikel'));
    });

    test(
      'requestCheckpointCompletion flags is_pending_completion and enqueues COMPLETE_CHECKPOINT outbox',
      () async {
        await db.shippingSessionsDao.insertSession(
          const ShippingSessionsTableCompanion(
            id: Value('sess_cp_test'),
            assignmentNo: Value('ASN-CP'),
            cargoName: Value('Batubara'),
            totalQuantity: Value(10000.0),
            unit: Value('MT'),
            status: Value('in_progress'),
            customerName: Value('PT Test'),
          ),
        );

        await db.sessionCheckpointsDao.insertCheckpoint(
          const SessionCheckpointsTableCompanion(
            id: Value('chk_cp_test'),
            shippingSessionId: Value('sess_cp_test'),
            sequence: Value(1),
            name: Value('Muat Tongkang'),
            status: Value('in_progress'),
            templateSnapshot: Value('{}'),
          ),
        );

        await repository.requestCheckpointCompletion(
          sessionId: 'sess_cp_test',
          checkpointId: 'chk_cp_test',
        );

        // Verify checkpoint local state
        final checkpoint = await db.sessionCheckpointsDao.getCheckpointById(
          'chk_cp_test',
        );
        expect(checkpoint, isNotNull);
        expect(checkpoint!.isPendingCompletion, isTrue);
        // Critical check: Lifecycle status must remain unchanged (server authoritative)
        expect(checkpoint.status, equals('in_progress'));

        // Verify outbox operation
        final outboxList = await db.outboxOperationsDao.getPendingOperations();
        final cpOp = outboxList.firstWhere(
          (o) => o.operationType == 'COMPLETE_CHECKPOINT',
        );
        expect(cpOp.entityType, equals('checkpoint'));
        expect(cpOp.entityId, equals('chk_cp_test'));
        expect(
          cpOp.endpointPath,
          equals(
            '/api/v1/sessions/sess_cp_test/checkpoints/chk_cp_test/complete',
          ),
        );
        expect(cpOp.httpMethod, equals('POST'));
        expect(cpOp.payloadJson, equals('{}'));
        expect(cpOp.status, equals('PENDING'));
        expect(cpOp.idempotencyKey.isNotEmpty, isTrue);
      },
    );
  });
}
