import '../../../../core/network/api_client.dart';
import '../../../../core/network/api_exception.dart';
import '../../../../core/utils/id_generator.dart';
import '../../domain/entities/movement.dart';
import '../../domain/repositories/movement_repository.dart';

/// Direct Laravel API implementation of [MovementRepository] for Online-Only Mode.
class OnlineMovementRepository implements MovementRepository {
  OnlineMovementRepository(this._apiClient);

  final ApiClient _apiClient;
  final Map<String, ({String id, String key})> _pendingCreateAttempts = {};
  final Map<String, String> _pendingUpdateKeys = {};

  /// Non-blocking server warnings returned by the latest [createMovement] call
  /// (e.g. `allocation_exceeds_remaining`, `similar_movement_name`).
  List<Map<String, dynamic>> lastWarnings = const [];

  bool _isRetryableFailure(ApiException e) =>
      e.isNetworkError ||
      e.statusCode == null ||
      e.statusCode == 408 ||
      e.statusCode == 429 ||
      e.statusCode! >= 500;

  @override
  Future<List<Movement>> getMovementsForCheckpoint({
    required String sessionId,
    required int sequence,
    required String checkpointId,
  }) async {
    final response = await _apiClient.get<List<dynamic>>(
      '/sessions/$sessionId/checkpoints/$checkpointId/movements',
    );

    if (!response.success || response.data == null) {
      throw ApiException(
        message: response.message.isNotEmpty
            ? response.message
            : 'Gagal memuat data armada dari server.',
      );
    }

    return response.data!
        .whereType<Map>()
        .map(
          (raw) => _mapMovementJson(
            Map<String, dynamic>.from(raw),
            fallbackCheckpointId: checkpointId,
            fallbackSequence: sequence,
          ),
        )
        .toList();
  }

  @override
  Stream<List<Movement>> watchMovementsForCheckpoint({
    required String sessionId,
    required int sequence,
    required String checkpointId,
  }) => Stream.fromFuture(
    getMovementsForCheckpoint(
      sessionId: sessionId,
      sequence: sequence,
      checkpointId: checkpointId,
    ),
  );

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
    lastWarnings = const [];

    dynamic normalizeMasterEntityId(dynamic value) {
      if (value is String) {
        return int.tryParse(value.trim()) ?? value;
      }
      return value;
    }

    final attemptSig =
    '$sessionId:$checkpointId:$movementName:$movementType:${bargeId ?? ''}:${truckId ?? ''}:${parentMovementId ?? ''}:${capacityTon ?? ''}:${callSign ?? ''}:${brandModel ?? ''}:${vendorName ?? ''}';
    final pending = _pendingCreateAttempts.putIfAbsent(
      attemptSig,
      () => (
        id: id.isNotEmpty ? id : IdGenerator.generateUlid(),
        key: IdGenerator.generateUuid(),
      ),
    );

    final effectiveId = pending.id;
    final payload = <String, dynamic>{
      'id': effectiveId,
      'movement_name': movementName,
      'movement_type': movementType,
      if (bargeId != null) 'barge_id': normalizeMasterEntityId(bargeId),
      if (truckId != null) 'truck_id': normalizeMasterEntityId(truckId),
      if (parentMovementId != null) 'parent_movement_id': parentMovementId,
      if (capacityTon != null && capacityTon > 0) 'capacity_ton': capacityTon,
      if (callSign != null && callSign.trim().isNotEmpty)
        'call_sign': callSign.trim(),
      if (brandModel != null && brandModel.trim().isNotEmpty)
        'brand_model': brandModel.trim(),
      if (vendorName != null && vendorName.trim().isNotEmpty)
        'vendor_name': vendorName.trim(),
      if (allocatedQuantity != null && allocatedQuantity > 0)
        'allocated_quantity': allocatedQuantity,
      if (allocatedUnit != null && allocatedUnit.trim().isNotEmpty)
        'allocated_unit': allocatedUnit.trim(),
      if (clientEventId != null && clientEventId.trim().isNotEmpty)
        'client_event_id': clientEventId.trim(),
    };

    try {
      final response = await _apiClient.post<Map<String, dynamic>>(
        '/sessions/$sessionId/checkpoints/$checkpointId/movements',
        data: payload,
        idempotencyKey: pending.key,
      );

      if (!response.success) {
        throw ApiException(
          message: response.message.isNotEmpty
              ? response.message
              : 'Gagal menambahkan armada.',
        );
      }

      _pendingCreateAttempts.remove(attemptSig);
      lastWarnings = response.warnings;

      final data = response.data;
      if (data != null) {
        return _mapMovementJson(
          data,
          fallbackCheckpointId: checkpointId,
          fallbackSequence: sequence,
        );
      }

      return Movement(
        id: effectiveId,
        originCheckpointId: checkpointId,
        parentMovementId: parentMovementId,
        movementName: movementName,
        movementType: movementType,
        sequence: sequence,
        status: 'in_progress',
        isPendingSync: false,
      );
    } on ApiException catch (e) {
      if (!_isRetryableFailure(e)) {
        _pendingCreateAttempts.remove(attemptSig);
      }
      rethrow;
    }
  }

  @override
  Future<void> updateMovementName({
    required String sessionId,
    required String movementId,
    required String newName,
  }) async {
    final attemptSig = '$sessionId:$movementId:$newName';
    final idempotencyKey = _pendingUpdateKeys.putIfAbsent(
      attemptSig,
      IdGenerator.generateUuid,
    );

    try {
      final response = await _apiClient.patch<Map<String, dynamic>>(
        '/sessions/$sessionId/movements/$movementId',
        data: {'movement_name': newName},
        idempotencyKey: idempotencyKey,
      );

      if (!response.success) {
        throw ApiException(
          message: response.message.isNotEmpty
              ? response.message
              : 'Gagal memperbarui nama armada.',
        );
      }

      _pendingUpdateKeys.remove(attemptSig);
    } on ApiException catch (e) {
      if (!_isRetryableFailure(e)) {
        _pendingUpdateKeys.remove(attemptSig);
      }
      rethrow;
    }
  }

  @override
  Future<void> refreshMovementsForCheckpoint({
    required String sessionId,
    required int sequence,
    required String checkpointId,
  }) async {
    await getMovementsForCheckpoint(
      sessionId: sessionId,
      sequence: sequence,
      checkpointId: checkpointId,
    );
  }

  @override
  Future<void> deleteMovement({
    required String sessionId,
    required String movementId,
  }) async {
    final response = await _apiClient.delete<dynamic>(
      '/sessions/$sessionId/movements/$movementId',
    );
    if (!response.success) {
      throw ApiException(
        message: response.message.isNotEmpty
            ? response.message
            : 'Gagal menghapus armada.',
      );
    }
  }

  Movement _mapMovementJson(
    Map<String, dynamic> raw, {
    required String fallbackCheckpointId,
    required int fallbackSequence,
  }) {
    final allocatedQty = (raw['allocated_quantity'] as num?)?.toDouble();
    final movedQty =
        (raw['moved_quantity'] as num?)?.toDouble() ??
        (raw['reported_quantity'] as num?)?.toDouble();

    return Movement(
      id: raw['id']?.toString() ?? '',
      originCheckpointId:
          raw['session_checkpoint_id']?.toString() ?? fallbackCheckpointId,
      parentMovementId: raw['parent_movement_id']?.toString(),
      movementName: raw['movement_name']?.toString() ?? 'Movement',
      movementType: raw['movement_type']?.toString() ?? 'TONGKANG',
      allocatedQuantity: allocatedQty,
      movedQuantity: movedQty,
      sequence: (raw['sequence'] as num?)?.toInt() ?? fallbackSequence,
      status: raw['status']?.toString().toLowerCase() ?? 'in_progress',
      isPendingSync: false,
      syncedAt: raw['updated_at']?.toString(),
    );
  }
}
