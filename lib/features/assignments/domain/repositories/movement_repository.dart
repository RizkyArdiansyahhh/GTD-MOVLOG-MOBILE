import '../entities/movement.dart';

/// Abstract domain repository contract for physical movements (Tongkang, Truck).
abstract class MovementRepository {
  /// Resolves movements for a checkpoint.
  /// Step 1 & 3: retrieves movements originating at [checkpointId].
  /// Step 2: resolves movements originating from Step 1 of [sessionId].
  /// Step 4: resolves movements originating from Step 3 of [sessionId].
  Future<List<Movement>> getMovementsForCheckpoint({
    required String sessionId,
    required int sequence,
    required String checkpointId,
  });

  /// Reactive stream of movements for a checkpoint.
  Stream<List<Movement>> watchMovementsForCheckpoint({
    required String sessionId,
    required int sequence,
    required String checkpointId,
  });

  /// Atomically inserts local Movement, initializes draft Report, and enqueues CREATE_MOVEMENT outbox.
  /// Preserves caller-supplied [id] (client-generated ULID).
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
  });

  /// Atomically updates local movement name and enqueues UPDATE_MOVEMENT outbox.
  Future<void> updateMovementName({
    required String sessionId,
    required String movementId,
    required String newName,
  });

  /// Pulls latest movements for a checkpoint stage and selectively merges into local cache without overwriting dirty data.
  Future<void> refreshMovementsForCheckpoint({
    required String sessionId,
    required int sequence,
    required String checkpointId,
  });

  /// Deletes an unstarted physical movement from the session checkpoint.
  Future<void> deleteMovement({
    required String sessionId,
    required String movementId,
  });
}
