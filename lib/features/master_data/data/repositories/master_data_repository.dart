import 'dart:convert';
import 'package:drift/drift.dart';

import '../../../../core/database/app_database.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/network/api_exception.dart';
import '../../domain/entities/master_entities.dart';

abstract class MasterDataRepository {
  Future<void> syncMasterData();
  Future<List<MasterBarge>> getBarges();
  Future<List<MasterTruck>> getTrucks();
  Future<List<MasterBerth>> getBerths();
  Future<List<MasterStorageLocation>> getStorageLocations();
  Future<List<MasterDriver>> getDrivers();
}

class _MasterSyncSpec {
  const _MasterSyncSpec({
    required this.type,
    required this.endpoint,
    required this.extractName,
    required this.extractCode,
  });

  final String type;
  final String endpoint;
  final String Function(Map<String, dynamic>) extractName;
  final String? Function(Map<String, dynamic>) extractCode;
}

class _MasterFetchResult {
  const _MasterFetchResult({required this.spec, this.rows, this.error});

  final _MasterSyncSpec spec;
  final List<Map<String, dynamic>>? rows;
  final Object? error;
}

class OfflineMasterDataRepository implements MasterDataRepository {
  OfflineMasterDataRepository({
    required AppDatabase db,
    ApiClient? apiClient,
  })  : _db = db,
        _apiClient = apiClient;

  final AppDatabase _db;
  final ApiClient? _apiClient;
  Future<void>? _inFlightSync;

  static final List<_MasterSyncSpec> _syncSpecs = [
    _MasterSyncSpec(
      type: 'barge',
      endpoint: '/api/v1/master/barges',
      extractName: (b) => b['name']?.toString() ?? '',
      extractCode: (b) => b['call_sign']?.toString(),
    ),
    _MasterSyncSpec(
      type: 'truck',
      endpoint: '/api/v1/master/trucks',
      extractName: (t) => t['license_plate']?.toString() ?? '',
      extractCode: (t) => t['vendor_name']?.toString(),
    ),
    _MasterSyncSpec(
      type: 'berth',
      endpoint: '/api/v1/master/berths',
      extractName: (b) => b['name']?.toString() ?? '',
      extractCode: (b) => b['port_name']?.toString(),
    ),
    _MasterSyncSpec(
      type: 'storage_location',
      endpoint: '/api/v1/master/storage-locations',
      extractName: (s) => s['name']?.toString() ?? '',
      extractCode: (s) => s['area_code']?.toString(),
    ),
    _MasterSyncSpec(
      type: 'driver',
      endpoint: '/api/v1/master/drivers',
      extractName: (d) => d['name']?.toString() ?? '',
      extractCode: (d) => d['license_number']?.toString(),
    ),
  ];

  @override
  Future<void> syncMasterData() async {
    // Coalesce concurrent triggers (e.g. post-auth + dialog open) into one sync cycle.
    final existing = _inFlightSync;
    if (existing != null) {
      return existing;
    }

    final future = _performSyncMasterData();
    _inFlightSync = future;
    try {
      await future;
    } finally {
      if (identical(_inFlightSync, future)) {
        _inFlightSync = null;
      }
    }
  }

  Future<void> _performSyncMasterData() async {
    final apiClient = _apiClient;
    if (apiClient == null) return;

    final token = apiClient.authToken;
    if (token == null || token.isEmpty) return;

    final results = await Future.wait(
      _syncSpecs.map((spec) => _fetchMasterEndpoint(apiClient, spec)),
    );

    final now = DateTime.now().toUtc().toIso8601String();
    await _db.transaction(() async {
      for (final result in results) {
        final rows = result.rows;
        if (rows == null) continue; // Preserve existing cache on failed endpoint fetch.

        await _db.masterEntitiesDao.clearEntitiesByType(result.spec.type);

        final companions = <MasterEntitiesTableCompanion>[];
        for (final row in rows) {
          final idStr = row['id']?.toString().trim() ?? '';
          if (idStr.isEmpty) continue;

          companions.add(
            MasterEntitiesTableCompanion(
              type: Value(result.spec.type),
              id: Value(idStr),
              name: Value(result.spec.extractName(row)),
              code: Value(result.spec.extractCode(row)),
              metadataJson: Value(jsonEncode(row)),
              status: const Value('active'),
              syncedAt: Value(now),
            ),
          );
        }

        if (companions.isNotEmpty) {
          await _db.masterEntitiesDao.upsertEntities(companions);
        }
      }
    });

    for (final result in results) {
      if (result.error != null) {
        throw result.error!;
      }
    }
  }

  Future<_MasterFetchResult> _fetchMasterEndpoint(
    ApiClient apiClient,
    _MasterSyncSpec spec,
  ) async {
    try {
      final res = await apiClient.get<dynamic>(spec.endpoint);
      if (!res.success) {
        return _MasterFetchResult(
          spec: spec,
          error: ApiException(
            message: res.message.isNotEmpty
                ? res.message
                : 'Gagal memuat data master ${spec.type}.',
          ),
        );
      }

      final raw = res.data;
      List<dynamic>? rawList;
      if (raw is List) {
        rawList = raw;
      } else if (raw is Map && raw['data'] is List) {
        rawList = raw['data'] as List<dynamic>;
      }

      final rows = (rawList ?? const <dynamic>[])
          .whereType<Map>()
          .map((e) => Map<String, dynamic>.from(e))
          .toList();

      return _MasterFetchResult(spec: spec, rows: rows);
    } catch (e) {
      return _MasterFetchResult(spec: spec, error: e);
    }
  }

  Map<String, dynamic> _decodeMetadata(String? jsonStr) {
    if (jsonStr == null || jsonStr.isEmpty) return const <String, dynamic>{};
    try {
      final decoded = jsonDecode(jsonStr);
      if (decoded is Map) return Map<String, dynamic>.from(decoded);
    } catch (_) {}
    return const <String, dynamic>{};
  }

  @override
  Future<List<MasterBarge>> getBarges() async {
    final rows = await _db.masterEntitiesDao.getEntitiesByType('barge');
    return rows.map((r) {
      final meta = _decodeMetadata(r.metadataJson);
      return MasterBarge(
        id: r.id,
        name: r.name,
        callSign: r.code,
        capacityTon: meta['capacity_ton'] != null
            ? double.tryParse(meta['capacity_ton'].toString())
            : null,
      );
    }).toList();
  }

  @override
  Future<List<MasterTruck>> getTrucks() async {
    final rows = await _db.masterEntitiesDao.getEntitiesByType('truck');
    return rows.map((r) {
      final meta = _decodeMetadata(r.metadataJson);
      return MasterTruck(
        id: r.id,
        licensePlate: r.name,
        vendorName: r.code,
        brandModel: meta['brand_model']?.toString(),
        capacityTon: meta['capacity_ton'] != null
            ? double.tryParse(meta['capacity_ton'].toString())
            : null,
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
      final meta = _decodeMetadata(r.metadataJson);
      return MasterDriver(
        id: r.id,
        name: r.name,
        licenseNumber: r.code,
        phone: meta['phone']?.toString(),
      );
    }).toList();
  }
}

/// Direct Laravel API implementation of [MasterDataRepository] for Online-Only Mode.
class OnlineMasterDataRepository implements MasterDataRepository {
  OnlineMasterDataRepository({required ApiClient apiClient})
      : _apiClient = apiClient;

  final ApiClient _apiClient;

  Future<List<Map<String, dynamic>>> _fetchList(
    String endpoint,
    String entityLabel,
  ) async {
    final res = await _apiClient.get<dynamic>(endpoint);
    if (!res.success) {
      throw ApiException(
        message: res.message.isNotEmpty
            ? res.message
            : 'Gagal memuat data master $entityLabel.',
      );
    }

    final raw = res.data;
    List<dynamic>? rawList;
    if (raw is List) {
      rawList = raw;
    } else if (raw is Map && raw['data'] is List) {
      rawList = raw['data'] as List<dynamic>;
    }

    return (rawList ?? const <dynamic>[])
        .whereType<Map>()
        .map((e) => Map<String, dynamic>.from(e))
        .toList();
  }

  @override
  Future<void> syncMasterData() async {}

  @override
  Future<List<MasterBarge>> getBarges() async {
    final rows = await _fetchList('/master/barges', 'tongkang');
    return rows.map(MasterBarge.fromMap).toList();
  }

  @override
  Future<List<MasterTruck>> getTrucks() async {
    final rows = await _fetchList('/master/trucks', 'truk');
    return rows.map(MasterTruck.fromMap).toList();
  }

  @override
  Future<List<MasterBerth>> getBerths() async {
    final rows = await _fetchList('/master/berths', 'dermaga');
    return rows.map(MasterBerth.fromMap).toList();
  }

  @override
  Future<List<MasterStorageLocation>> getStorageLocations() async {
    final rows = await _fetchList('/master/storage-locations', 'lokasi storage');
    return rows.map(MasterStorageLocation.fromMap).toList();
  }

  @override
  Future<List<MasterDriver>> getDrivers() async {
    final rows = await _fetchList('/master/drivers', 'pengemudi');
    return rows.map(MasterDriver.fromMap).toList();
  }
}
