import 'dart:convert';
import 'package:drift/drift.dart';

import '../../../../core/database/app_database.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/utils/id_generator.dart';
import '../../domain/entities/movement.dart';
import '../../domain/repositories/movement_repository.dart';

/// Drift SQLite backed offline-first implementation of [MovementRepository].
class OfflineMovementRepository implements MovementRepository {
  OfflineMovementRepository(this._db, {ApiClient? apiClient})
    : _apiClient = apiClient;

  final AppDatabase _db;
  final ApiClient? _apiClient;

  @override
  Future<List<Movement>> getMovementsForCheckpoint({
    required String sessionId,
    required int sequence,
    required String checkpointId,
  }) async {
    final originChkId = await _resolveOriginCheckpointId(
      sessionId,
      sequence,
      checkpointId,
    );
    if (originChkId == null) return [];

    final rows = await _db.movementsDao.getMovementsByOriginCheckpoint(
      originChkId,
    );
    return rows.map(_mapToDomain).toList();
  }

  @override
  Stream<List<Movement>> watchMovementsForCheckpoint({
    required String sessionId,
    required int sequence,
    required String checkpointId,
  }) async* {
    final originChkId = await _resolveOriginCheckpointId(
      sessionId,
      sequence,
      checkpointId,
    );
    if (originChkId == null) {
      yield [];
      return;
    }

    yield* _db.movementsDao
        .watchMovementsByOriginCheckpoint(originChkId)
        .map((rows) => rows.map(_mapToDomain).toList());
  }

  @override
  Future<Movement> createMovement({
    required String id,
    required String sessionId,
    required String checkpointId,
    required String movementName,
    required String movementType,
    String? parentMovementId,
    int sequence = 0,
    dynamic bargeId,
    dynamic truckId,
    double? capacityTon,
    String? callSign,
    String? brandModel,
    String? vendorName,
    double? allocatedQuantity,
    String? allocatedUnit,
    String? clientEventId,
  }) async {
    final now = DateTime.now().toUtc().toIso8601String();
    final clientUlid = id.isNotEmpty ? id : IdGenerator.generateUlid();
    final reportId = IdGenerator.generateUlid();
    final outboxId = IdGenerator.generateUuid();
    final idempotencyKey = IdGenerator.generateUuid();

    dynamic normalizeMasterEntityId(dynamic value) {
      if (value is String) {
        return int.tryParse(value.trim()) ?? value;
      }
      return value;
    }

    final payloadMap = <String, dynamic>{
      'id': clientUlid,
      'movement_name': movementName,
      'movement_type': movementType,
      if (bargeId != null) 'barge_id': normalizeMasterEntityId(bargeId),
      if (truckId != null) 'truck_id': normalizeMasterEntityId(truckId),
      if (parentMovementId != null) 'parent_movement_id': parentMovementId,
    };

    // Atomic transaction: Insert Movement + Initialize Report + Enqueue Outbox
    await _db.transaction(() async {
      // 1. Insert Movement
      await _db.movementsDao.insertMovement(
        MovementsTableCompanion(
          id: Value(clientUlid),
          originCheckpointId: Value(checkpointId),
          parentMovementId: Value(parentMovementId),
          movementName: Value(movementName),
          movementType: Value(movementType),
          sequence: Value(sequence),
          status: const Value('in_progress'),
          isPendingSync: const Value(true),
        ),
      );

      // 2. Initialize draft Report for this movement at its originating checkpoint
      await _db.reportsDao.insertReport(
        ReportsTableCompanion(
          id: Value(reportId),
          sessionCheckpointId: Value(checkpointId),
          movementId: Value(clientUlid),
          status: const Value('in_progress'),
          isPendingSync: const Value(true),
        ),
      );

      // 3. Insert Outbox Operation
      await _db.outboxOperationsDao.insertOperation(
        OutboxOperationsTableCompanion(
          id: Value(outboxId),
          operationType: const Value('CREATE_MOVEMENT'),
          entityType: const Value('movement'),
          entityId: Value(clientUlid),
          endpointPath: Value(
            '/api/v1/sessions/$sessionId/checkpoints/$checkpointId/movements',
          ),
          httpMethod: const Value('POST'),
          payloadJson: Value(jsonEncode(payloadMap)),
          idempotencyKey: Value(idempotencyKey),
          status: const Value('PENDING'),
          createdAt: Value(now),
          updatedAt: Value(now),
        ),
      );
    });

    final storedRow = await _db.movementsDao.getMovementById(clientUlid);
    return _mapToDomain(storedRow!);
  }

  @override
  Future<void> updateMovementName({
    required String sessionId,
    required String movementId,
    required String newName,
  }) async {
    final now = DateTime.now().toUtc().toIso8601String();
    final outboxId = IdGenerator.generateUuid();
    final idempotencyKey = IdGenerator.generateUuid();

    final payloadMap = <String, dynamic>{'movement_name': newName};

    // Atomic transaction: Update Name + Set isPendingSync=true + Enqueue Outbox
    await _db.transaction(() async {
      // 1. Update local movement name & set isPendingSync = true
      await (_db.update(_db.movementsTable)
            ..where((t) => t.id.equals(movementId)))
          .write(
        MovementsTableCompanion(
          movementName: Value(newName),
          isPendingSync: const Value(true),
        ),
      );

      // 2. Insert Outbox Operation
      await _db.into(_db.outboxOperationsTable).insert(
        OutboxOperationsTableCompanion(
          id: Value(outboxId),
          operationType: const Value('UPDATE_MOVEMENT'),
          entityType: const Value('movement'),
          entityId: Value(movementId),
          endpointPath: Value(
            '/api/v1/sessions/$sessionId/movements/$movementId',
          ),
          httpMethod: const Value('PATCH'),
          payloadJson: Value(jsonEncode(payloadMap)),
          idempotencyKey: Value(idempotencyKey),
          status: const Value('PENDING'),
          createdAt: Value(now),
          updatedAt: Value(now),
        ),
      );
    });
  }

  Future<String?> _resolveOriginCheckpointId(
    String sessionId,
    int sequence,
    String checkpointId,
  ) async {
    if (sequence == 1 || sequence == 3) {
      return checkpointId;
    } else if (sequence == 2) {
      // Step 2 reuses Step 1 Tongkang rows
      final step1 = await _db.sessionCheckpointsDao.getCheckpointBySequence(
        sessionId,
        1,
      );
      return step1?.id;
    } else if (sequence == 4) {
      // Step 4 reuses Step 3 Truck rows
      final step3 = await _db.sessionCheckpointsDao.getCheckpointBySequence(
        sessionId,
        3,
      );
      return step3?.id;
    }
    return checkpointId;
  }

  Movement _mapToDomain(MovementsTableData row) {
    return Movement(
      id: row.id,
      originCheckpointId: row.originCheckpointId,
      parentMovementId: row.parentMovementId,
      movementName: row.movementName,
      movementType: row.movementType,
      allocatedQuantity: row.allocatedQuantity,
      movedQuantity: row.movedQuantity,
      sequence: row.sequence,
      status: row.status,
      isPendingSync: row.isPendingSync,
      syncedAt: row.syncedAt,
    );
  }

  @override
  Future<void> refreshMovementsForCheckpoint({
    required String sessionId,
    required int sequence,
    required String checkpointId,
  }) async {
    if (_apiClient == null) return;

    final originChkId = await _resolveOriginCheckpointId(
      sessionId,
      sequence,
      checkpointId,
    );
    if (originChkId == null) return;

    final response = await _apiClient.get<List<dynamic>>(
      '/sessions/$sessionId/checkpoints/$checkpointId/movements',
    );
    if (!response.success || response.data == null) return;

    final now = DateTime.now().toUtc().toIso8601String();
    final serverMovements = response.data!;

    await _db.transaction(() async {
      for (final raw in serverMovements) {
        if (raw is! Map<String, dynamic>) continue;
        final movementId = raw['id']?.toString() ?? '';
        if (movementId.isEmpty) continue;

        // 1. Fetch local movement if it exists
        final localMov = await _db.movementsDao.getMovementById(movementId);

        // 2. Check dirty state:
        // Movement is dirty if local isPendingSync == true OR active outbox operation exists (CREATE or UPDATE)
        final pendingOutbox =
            await (_db.select(_db.outboxOperationsTable)..where(
                  (t) =>
                      (t.operationType.equals('CREATE_MOVEMENT') |
                          t.operationType.equals('UPDATE_MOVEMENT')) &
                      t.entityId.equals(movementId) &
                      t.status.isIn(['PENDING', 'IN_FLIGHT', 'FAILED']),
                ))
                .get();

        final isDirty =
            (localMov?.isPendingSync == true) || pendingOutbox.isNotEmpty;

        String finalName;
        bool finalIsPendingSync;

        if (isDirty && localMov != null) {
          // Preserve local dirty movement name and pending sync flag
          finalName = localMov.movementName;
          finalIsPendingSync = true;
        } else {
          // Clean: accept server movement name
          finalName =
              raw['movement_name']?.toString() ??
              (localMov?.movementName ?? 'Movement');
          finalIsPendingSync = false;
        }

        final serverOriginChkId = raw['session_checkpoint_id']?.toString();
        // If local movement exists, preserve local originCheckpointId (especially for Step 2/4 reuse)
        final resolvedOrigin =
            localMov?.originCheckpointId ??
            (serverOriginChkId != null && serverOriginChkId.isNotEmpty
                ? serverOriginChkId
                : originChkId);

        final serverAllocatedQty = (raw['allocated_quantity'] as num?)?.toDouble() ??
            localMov?.allocatedQuantity;
        final serverMovedQty = (raw['moved_quantity'] as num?)?.toDouble() ??
            (raw['reported_quantity'] as num?)?.toDouble() ??
            localMov?.movedQuantity;

        await _db.movementsDao.upsertMovement(
          MovementsTableCompanion(
            id: Value(movementId),
            originCheckpointId: Value(resolvedOrigin),
            parentMovementId: Value(
              raw['parent_movement_id']?.toString() ??
                  localMov?.parentMovementId,
            ),
            movementName: Value(finalName),
            movementType: Value(
              raw['movement_type']?.toString() ??
                  (localMov?.movementType ?? 'TONGKANG'),
            ),
            allocatedQuantity: Value(serverAllocatedQty),
            movedQuantity: Value(serverMovedQty),
            sequence: Value(
              (raw['sequence'] as num?)?.toInt() ?? (localMov?.sequence ?? 0),
            ),
            status: Value(
              raw['status']?.toString() ?? (localMov?.status ?? 'in_progress'),
            ),
            isPendingSync: Value(finalIsPendingSync),
            syncedAt: Value(now),
          ),
        );
      }
    });
  }

  @override
  Future<void> deleteMovement({
    required String sessionId,
    required String movementId,
  }) async {
    await _db.movementsDao.deleteMovementById(movementId);
  }
}
