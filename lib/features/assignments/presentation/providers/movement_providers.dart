import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/sync/sync_providers.dart';
import '../../data/repositories/online_movement_repository.dart';
import '../../domain/entities/movement.dart';
import '../../domain/repositories/movement_repository.dart';

/// Provider for [MovementRepository] interface using Online-Only API repository.
final movementRepositoryProvider = Provider<MovementRepository>((ref) {
  final apiClient = ref.watch(apiClientProvider);
  return OnlineMovementRepository(apiClient);
});

/// FutureProvider for fetching movements for a specific checkpoint directly from Laravel API.
final checkpointMovementsProvider =
    FutureProvider.family<
      List<Movement>,
      ({String sessionId, int sequence, String checkpointId})
    >((ref, arg) async {
      final repository = ref.watch(movementRepositoryProvider);
      return repository.getMovementsForCheckpoint(
        sessionId: arg.sessionId,
        sequence: arg.sequence,
        checkpointId: arg.checkpointId,
      );
    });

/// StreamProvider bridging [checkpointMovementsProvider] for UI consumers.
final watchCheckpointMovementsProvider =
    StreamProvider.family<
      List<Movement>,
      ({String sessionId, int sequence, String checkpointId})
    >((ref, arg) async* {
      yield await ref.watch(checkpointMovementsProvider(arg).future);
    });
