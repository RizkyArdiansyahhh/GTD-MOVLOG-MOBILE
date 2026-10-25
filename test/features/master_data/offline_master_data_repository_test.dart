import 'dart:convert';
import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gtd_mobile_app/core/database/app_database.dart';
import 'package:gtd_mobile_app/features/master_data/data/repositories/master_data_repository.dart';

void main() {
  late AppDatabase db;
  late OfflineMasterDataRepository repo;

  setUp(() {
    db = AppDatabase(
      NativeDatabase.memory(
        setup: (rawDb) {
          rawDb.execute('PRAGMA foreign_keys = ON;');
        },
      ),
    );
    repo = OfflineMasterDataRepository(db: db);
  });

  tearDown(() async {
    await db.close();
  });

  group('OfflineMasterDataRepository Tests', () {
    test('1. Empty cache returns empty list without synthesizing fake data', () async {
      final barges = await repo.getBarges();
      final trucks = await repo.getTrucks();
      final berths = await repo.getBerths();
      final storages = await repo.getStorageLocations();
      final drivers = await repo.getDrivers();

      expect(barges, isEmpty);
      expect(trucks, isEmpty);
      expect(berths, isEmpty);
      expect(storages, isEmpty);
      expect(drivers, isEmpty);
    });

    test('2. Populated cache returns active master records with stable UUID and metadata', () async {
      final now = DateTime.now().toUtc().toIso8601String();

      // Upsert master barge
      await db.masterEntitiesDao.upsertEntities([
        MasterEntitiesTableCompanion(
          type: const Value('barge'),
          id: const Value('barge-uuid-001'),
          name: const Value('BG KALIMANTAN 01'),
          code: const Value('BG-KLM-01'),
          status: const Value('active'),
          metadataJson: Value(jsonEncode({'capacity_ton': 4500})),
          syncedAt: Value(now),
        ),
        MasterEntitiesTableCompanion(
          type: const Value('truck'),
          id: const Value('truck-uuid-001'),
          name: const Value('KT 8821 NA'),
          code: const Value('PT Samudera Logistik'),
          status: const Value('active'),
          metadataJson: Value(jsonEncode({'capacity_ton': 25, 'vendor_name': 'PT Samudera Logistik'})),
          syncedAt: Value(now),
        ),
        MasterEntitiesTableCompanion(
          type: const Value('berth'),
          id: const Value('berth-uuid-001'),
          name: const Value('Dermaga Semayang 01'),
          code: const Value('Pelabuhan Semayang'),
          status: const Value('active'),
          metadataJson: Value(jsonEncode({'port_name': 'Pelabuhan Semayang'})),
          syncedAt: Value(now),
        ),
        MasterEntitiesTableCompanion(
          type: const Value('storage_location'),
          id: const Value('storage-uuid-001'),
          name: const Value('Lapangan Penumpukan Blok B'),
          code: const Value('YARD-B'),
          status: const Value('active'),
          metadataJson: Value(jsonEncode({'area_code': 'YARD-B'})),
          syncedAt: Value(now),
        ),
        MasterEntitiesTableCompanion(
          type: const Value('driver'),
          id: const Value('driver-uuid-001'),
          name: const Value('Bambang Pamungkas'),
          code: const Value('SIM-B2-9988'),
          status: const Value('active'),
          metadataJson: Value(jsonEncode({'phone': '08123456789', 'license_number': 'SIM-B2-9988'})),
          syncedAt: Value(now),
        ),
      ]);

      final barges = await repo.getBarges();
      expect(barges.length, equals(1));
      expect(barges.first.id, equals('barge-uuid-001'));
      expect(barges.first.name, equals('BG KALIMANTAN 01'));
      expect(barges.first.capacityTon, equals(4500.0));

      final trucks = await repo.getTrucks();
      expect(trucks.length, equals(1));
      expect(trucks.first.id, equals('truck-uuid-001'));
      expect(trucks.first.licensePlate, equals('KT 8821 NA'));
      expect(trucks.first.vendorName, equals('PT Samudera Logistik'));

      final berths = await repo.getBerths();
      expect(berths.length, equals(1));
      expect(berths.first.id, equals('berth-uuid-001'));
      expect(berths.first.name, equals('Dermaga Semayang 01'));

      final storages = await repo.getStorageLocations();
      expect(storages.length, equals(1));
      expect(storages.first.id, equals('storage-uuid-001'));
      expect(storages.first.name, equals('Lapangan Penumpukan Blok B'));

      final drivers = await repo.getDrivers();
      expect(drivers.length, equals(1));
      expect(drivers.first.id, equals('driver-uuid-001'));
      expect(drivers.first.name, equals('Bambang Pamungkas'));
      expect(drivers.first.licenseNumber, equals('SIM-B2-9988'));
    });

    test('3. Inactive master records are not returned for operational selection', () async {
      final now = DateTime.now().toUtc().toIso8601String();

      await db.masterEntitiesDao.upsertEntities([
        MasterEntitiesTableCompanion(
          type: const Value('barge'),
          id: const Value('barge-inactive'),
          name: const Value('BG RUSAK 99'),
          status: const Value('inactive'),
          syncedAt: Value(now),
        ),
      ]);

      final barges = await repo.getBarges();
      expect(barges, isEmpty);
    });
  });
}
