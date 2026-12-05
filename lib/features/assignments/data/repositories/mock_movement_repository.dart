import 'dart:async';

import '../../domain/entities/movement.dart';
import '../../domain/repositories/movement_repository.dart';

/// Mock in-memory implementation of [MovementRepository] for unit/widget tests and offline mocks.
class MockMovementRepository implements MovementRepository {
  MockMovementRepository({List<Movement>? initialMovements}) {
    if (initialMovements != null) {
      _movements.addAll(initialMovements);
    } else {
      _movements.addAll([
        const Movement(
          id: 'mov-001',
          originCheckpointId: 'chk-001',
          movementName: 'Tongkang Maju Jaya',
          movementType: 'TONGKANG',
          sequence: 1,
          status: 'in_progress',
        ),
      ]);
    }
  }

  final List<Movement> _movements = [];
  final _streamController = StreamController<List<Movement>>.broadcast();

  @override
  Future<List<Movement>> getMovementsForCheckpoint({
    required String sessionId,
    required int sequence,
    required String checkpointId,
  }) async {
    return _filterMovements(sequence, checkpointId);
  }

  @override
  Stream<List<Movement>> watchMovementsForCheckpoint({
    required String sessionId,
    required int sequence,
    required String checkpointId,
  }) async* {
    yield _filterMovements(sequence, checkpointId);
    yield* _streamController.stream.map(
      (_) => _filterMovements(sequence, checkpointId),
    );
  }

  List<Movement> _filterMovements(int sequence, String checkpointId) {
    if (sequence <= 2) {
      return _movements
          .where((m) => m.movementType.toUpperCase() == 'TONGKANG')
          .toList();
    } else {
      return _movements
          .where((m) => m.movementType.toUpperCase() == 'TRUCK')
          .toList();
    }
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
    final movement = Movement(
      id: id.isNotEmpty ? id : 'mov-${DateTime.now().millisecondsSinceEpoch}',
      originCheckpointId: checkpointId,
      parentMovementId: parentMovementId,
      movementName: movementName,
      movementType: movementType,
      sequence: sequence,
      status: 'in_progress',
    );
    _movements.add(movement);
    _streamController.add(List.unmodifiable(_movements));
    return movement;
  }

  @override
  Future<void> updateMovementName({
    required String sessionId,
    required String movementId,
    required String newName,
  }) async {
    final index = _movements.indexWhere((m) => m.id == movementId);
    if (index != -1) {
      _movements[index] = _movements[index].copyWith(movementName: newName);
      _streamController.add(List.unmodifiable(_movements));
    }
  }

  @override
  Future<void> refreshMovementsForCheckpoint({
    required String sessionId,
    required int sequence,
    required String checkpointId,
  }) async {
    // No-op for mock
  }

  @override
  Future<void> deleteMovement({
    required String sessionId,
    required String movementId,
  }) async {
    _movements.removeWhere((m) => m.id == movementId);
    _streamController.add(List.unmodifiable(_movements));
  }

  void dispose() {
    _streamController.close();
  }
}
