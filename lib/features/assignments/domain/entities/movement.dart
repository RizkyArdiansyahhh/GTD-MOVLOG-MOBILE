/// Domain entity representing a physical transportation movement (e.g. Tongkang, Truck).
class Movement {
  const Movement({
    required this.id,
    required this.originCheckpointId,
    this.parentMovementId,
    required this.movementName,
    required this.movementType,
    this.allocatedQuantity,
    this.movedQuantity,
    this.sequence = 0,
    required this.status,
    this.isPendingSync = false,
    this.syncedAt,
  });

  final String id;
  final String originCheckpointId;
  final String? parentMovementId;
  final String movementName;
  final String movementType; // 'TONGKANG' | 'TRUCK'
  final double? allocatedQuantity;
  final double? movedQuantity;
  final int sequence;
  final String status;
  final bool isPendingSync;
  final String? syncedAt;

  Movement copyWith({
    String? movementName,
    String? status,
    double? allocatedQuantity,
    double? movedQuantity,
    bool? isPendingSync,
    String? syncedAt,
  }) {
    return Movement(
      id: id,
      originCheckpointId: originCheckpointId,
      parentMovementId: parentMovementId,
      movementName: movementName ?? this.movementName,
      movementType: movementType,
      allocatedQuantity: allocatedQuantity ?? this.allocatedQuantity,
      movedQuantity: movedQuantity ?? this.movedQuantity,
      sequence: sequence,
      status: status ?? this.status,
      isPendingSync: isPendingSync ?? this.isPendingSync,
      syncedAt: syncedAt ?? this.syncedAt,
    );
  }
}
