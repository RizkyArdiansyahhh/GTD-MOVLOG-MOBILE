import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/database/database_provider.dart';
import '../../../../core/sync/sync_providers.dart';
import '../../domain/entities/master_entities.dart';
import '../../data/repositories/master_data_repository.dart';

final masterDataRepositoryProvider = Provider<MasterDataRepository>((ref) {
  final db = ref.watch(appDatabaseProvider);
  final apiClient = ref.watch(apiClientProvider);
  return OfflineMasterDataRepository(db: db, apiClient: apiClient);
});

final masterBargesProvider = FutureProvider<List<MasterBarge>>((ref) async {
  final repo = ref.watch(masterDataRepositoryProvider);
  return repo.getBarges();
});

final masterTrucksProvider = FutureProvider<List<MasterTruck>>((ref) async {
  final repo = ref.watch(masterDataRepositoryProvider);
  return repo.getTrucks();
});

final masterBerthsProvider = FutureProvider<List<MasterBerth>>((ref) async {
  final repo = ref.watch(masterDataRepositoryProvider);
  return repo.getBerths();
});

final masterStorageLocationsProvider =
    FutureProvider<List<MasterStorageLocation>>((ref) async {
  final repo = ref.watch(masterDataRepositoryProvider);
  return repo.getStorageLocations();
});

final masterDriversProvider = FutureProvider<List<MasterDriver>>((ref) async {
  final repo = ref.watch(masterDataRepositoryProvider);
  return repo.getDrivers();
});
