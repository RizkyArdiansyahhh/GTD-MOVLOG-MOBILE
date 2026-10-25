import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/database/database_provider.dart';
import '../../../../core/sync/sync_providers.dart';
import '../../data/repositories/offline_movement_repository.dart';
import '../../domain/entities/movement.dart';
import '../../domain/repositories/movement_repository.dart';

/// Provider for [MovementRepository] interface, defaulting to [OfflineMovementRepository].
final movementRepositoryProvider = Provider<MovementRepository>((ref) {
  final db = ref.watch(appDatabaseProvider);
  final apiClient = ref.watch(apiClientProvider);
  return OfflineMovementRepository(db, apiClient: apiClient);
});

/// FutureProvider for fetching movements for a specific checkpoint.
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

/// StreamProvider for watching movements for a specific checkpoint in real time.
final watchCheckpointMovementsProvider =
    StreamProvider.family<
      List<Movement>,
      ({String sessionId, int sequence, String checkpointId})
    >((ref, arg) {
      final repository = ref.watch(movementRepositoryProvider);
      return repository.watchMovementsForCheckpoint(
        sessionId: arg.sessionId,
        sequence: arg.sequence,
        checkpointId: arg.checkpointId,
      );
    });
