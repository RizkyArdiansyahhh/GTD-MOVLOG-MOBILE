import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/sync/sync_providers.dart';
import '../../data/repositories/master_data_repository.dart';
import '../../domain/entities/master_entities.dart';

final masterDataRepositoryProvider = Provider<MasterDataRepository>((ref) {
  final apiClient = ref.watch(apiClientProvider);
  return OnlineMasterDataRepository(apiClient: apiClient);
});

final masterBargesProvider = FutureProvider<List<MasterBarge>>((ref) async {
  return ref.watch(masterDataRepositoryProvider).getBarges();
});

final masterTrucksProvider = FutureProvider<List<MasterTruck>>((ref) async {
  return ref.watch(masterDataRepositoryProvider).getTrucks();
});

final masterBerthsProvider = FutureProvider<List<MasterBerth>>((ref) async {
  return ref.watch(masterDataRepositoryProvider).getBerths();
});

final masterStorageLocationsProvider =
    FutureProvider<List<MasterStorageLocation>>((ref) async {
  return ref.watch(masterDataRepositoryProvider).getStorageLocations();
});

final masterDriversProvider = FutureProvider<List<MasterDriver>>((ref) async {
  return ref.watch(masterDataRepositoryProvider).getDrivers();
});

/// Refreshes all master data providers directly from the live backend API.
final masterDataSyncActionProvider =
    Provider<Future<void> Function({bool rethrowOnError})>((ref) {
  return ({bool rethrowOnError = false}) async {
    final repo = ref.read(masterDataRepositoryProvider);
    try {
      await repo.syncMasterData();
      ref.invalidate(masterBargesProvider);
      ref.invalidate(masterTrucksProvider);
      ref.invalidate(masterBerthsProvider);
      ref.invalidate(masterStorageLocationsProvider);
      ref.invalidate(masterDriversProvider);
      await Future.wait([
        ref.read(masterBargesProvider.future),
        ref.read(masterTrucksProvider.future),
        ref.read(masterBerthsProvider.future),
        ref.read(masterStorageLocationsProvider.future),
        ref.read(masterDriversProvider.future),
      ]);
    } catch (_) {
      if (rethrowOnError) rethrow;
    }
  };
});

/// Background master data sync coordinator disabled in Online-Only Mode.
final masterDataSyncCoordinatorProvider = Provider<void>((ref) {});
