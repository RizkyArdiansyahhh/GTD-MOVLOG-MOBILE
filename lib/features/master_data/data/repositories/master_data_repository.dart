import 'dart:convert';
import 'package:drift/drift.dart';

import '../../../../core/database/app_database.dart';
import '../../../../core/network/api_client.dart';
import '../../domain/entities/master_entities.dart';

abstract class MasterDataRepository {
  Future<void> syncMasterData();
  Future<List<MasterBarge>> getBarges();
  Future<List<MasterTruck>> getTrucks();
  Future<List<MasterBerth>> getBerths();
  Future<List<MasterStorageLocation>> getStorageLocations();
  Future<List<MasterDriver>> getDrivers();
}

class OfflineMasterDataRepository implements MasterDataRepository {
  OfflineMasterDataRepository({
    required AppDatabase db,
    ApiClient? apiClient,
  })  : _db = db,
        _apiClient = apiClient;

  final AppDatabase _db;
  final ApiClient? _apiClient;

  @override
  Future<void> syncMasterData() async {
    if (_apiClient == null) return;

    final now = DateTime.now().toUtc().toIso8601String();
    final companions = <MasterEntitiesTableCompanion>[];

    // Helper to fetch and extract list from API
    Future<List<Map<String, dynamic>>> fetchList(String path) async {
      try {
        final res = await _apiClient.get<dynamic>(path);
        final raw = res.data;
        if (raw is Map<String, dynamic> && raw['data'] is List) {
          return (raw['data'] as List).cast<Map<String, dynamic>>();
        } else if (raw is List) {
          return raw.cast<Map<String, dynamic>>();
        }
      } catch (_) {
        // Retain local cache on network error
      }
      return [];
    }

    // 1. Barges
    final barges = await fetchList('/api/v1/master/barges');
    for (final b in barges) {
      companions.add(
        MasterEntitiesTableCompanion(
          type: const Value('barge'),
          id: Value(b['id'].toString()),
          name: Value(b['name']?.toString() ?? ''),
          code: Value(b['call_sign']?.toString()),
          metadataJson: Value(jsonEncode(b)),
          status: const Value('active'),
          syncedAt: Value(now),
        ),
      );
    }

    // 2. Trucks
    final trucks = await fetchList('/api/v1/master/trucks');
    for (final t in trucks) {
      companions.add(
        MasterEntitiesTableCompanion(
          type: const Value('truck'),
          id: Value(t['id'].toString()),
          name: Value(t['license_plate']?.toString() ?? ''),
          code: Value(t['vendor_name']?.toString()),
          metadataJson: Value(jsonEncode(t)),
          status: const Value('active'),
          syncedAt: Value(now),
        ),
      );
    }

    // 3. Berths
    final berths = await fetchList('/api/v1/master/berths');
    for (final berth in berths) {
      companions.add(
        MasterEntitiesTableCompanion(
          type: const Value('berth'),
          id: Value(berth['id'].toString()),
          name: Value(berth['name']?.toString() ?? ''),
          code: Value(berth['port_name']?.toString()),
          metadataJson: Value(jsonEncode(berth)),
          status: const Value('active'),
          syncedAt: Value(now),
        ),
      );
    }

    // 4. Storage Locations
    final storages = await fetchList('/api/v1/master/storage-locations');
    for (final s in storages) {
      companions.add(
        MasterEntitiesTableCompanion(
          type: const Value('storage_location'),
          id: Value(s['id'].toString()),
          name: Value(s['name']?.toString() ?? ''),
          code: Value(s['area_code']?.toString()),
          metadataJson: Value(jsonEncode(s)),
          status: const Value('active'),
          syncedAt: Value(now),
        ),
      );
    }

    // 5. Drivers
    final drivers = await fetchList('/api/v1/master/drivers');
    for (final d in drivers) {
      companions.add(
        MasterEntitiesTableCompanion(
          type: const Value('driver'),
          id: Value(d['id'].toString()),
          name: Value(d['name']?.toString() ?? ''),
          code: Value(d['license_number']?.toString()),
          metadataJson: Value(jsonEncode(d)),
          status: const Value('active'),
          syncedAt: Value(now),
        ),
      );
    }

    if (companions.isNotEmpty) {
      await _db.masterEntitiesDao.upsertEntities(companions);
    }
  }

  @override
  Future<List<MasterBarge>> getBarges() async {
    final rows = await _db.masterEntitiesDao.getEntitiesByType('barge');
    return rows.map((r) {
      final meta = r.metadataJson != null ? jsonDecode(r.metadataJson!) as Map<String, dynamic> : <String, dynamic>{};
      return MasterBarge(
        id: r.id,
        name: r.name,
        callSign: r.code,
        capacityTon: meta['capacity_ton'] != null ? double.tryParse(meta['capacity_ton'].toString()) : null,
      );
    }).toList();
  }

  @override
  Future<List<MasterTruck>> getTrucks() async {
    final rows = await _db.masterEntitiesDao.getEntitiesByType('truck');
    return rows.map((r) {
      final meta = r.metadataJson != null ? jsonDecode(r.metadataJson!) as Map<String, dynamic> : <String, dynamic>{};
      return MasterTruck(
        id: r.id,
        licensePlate: r.name,
        vendorName: r.code,
        brandModel: meta['brand_model']?.toString(),
        capacityTon: meta['capacity_ton'] != null ? double.tryParse(meta['capacity_ton'].toString()) : null,
      );
    }).toList();
  }

  @override
  Future<List<MasterBerth>> getBerths() async {
    final rows = await _db.masterEntitiesDao.getEntitiesByType('berth');
    return rows.map((r) {
      return MasterBerth(
        id: r.id,
        name: r.name,
        portName: r.code,
      );
    }).toList();
  }

  @override
  Future<List<MasterStorageLocation>> getStorageLocations() async {
    final rows = await _db.masterEntitiesDao.getEntitiesByType('storage_location');
    return rows.map((r) {
      return MasterStorageLocation(
        id: r.id,
        name: r.name,
        areaCode: r.code,
      );
    }).toList();
  }

  @override
  Future<List<MasterDriver>> getDrivers() async {
    final rows = await _db.masterEntitiesDao.getEntitiesByType('driver');
    return rows.map((r) {
      final meta = r.metadataJson != null ? jsonDecode(r.metadataJson!) as Map<String, dynamic> : <String, dynamic>{};
      return MasterDriver(
        id: r.id,
        name: r.name,
        licenseNumber: r.code,
        phone: meta['phone']?.toString(),
      );
    }).toList();
  }
}
