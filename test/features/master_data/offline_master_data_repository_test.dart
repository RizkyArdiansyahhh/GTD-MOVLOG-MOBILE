import 'dart:async';
import 'dart:convert';
import 'package:dio/dio.dart';
import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gtd_mobile_app/core/database/app_database.dart';
import 'package:gtd_mobile_app/core/database/database_provider.dart';
import 'package:gtd_mobile_app/core/network/api_client.dart';
import 'package:gtd_mobile_app/core/network/api_exception.dart';
import 'package:gtd_mobile_app/core/network/connectivity/connectivity_providers.dart';
import 'package:gtd_mobile_app/core/network/connectivity/connectivity_source.dart';
import 'package:gtd_mobile_app/core/network/connectivity/connectivity_status.dart';
import 'package:gtd_mobile_app/core/sync/sync_providers.dart';
import 'package:gtd_mobile_app/features/auth/domain/entities/auth_session.dart';
import 'package:gtd_mobile_app/features/auth/domain/entities/auth_user.dart';
import 'package:gtd_mobile_app/features/auth/domain/repositories/auth_repository.dart';
import 'package:gtd_mobile_app/features/auth/presentation/providers/auth_providers.dart';
import 'package:gtd_mobile_app/features/master_data/data/repositories/master_data_repository.dart';
import 'package:gtd_mobile_app/features/master_data/domain/entities/master_entities.dart';
import 'package:gtd_mobile_app/features/master_data/presentation/providers/master_data_providers.dart';

class _TestHttpAdapter implements HttpClientAdapter {
  _TestHttpAdapter(this.handler);

  final Future<ResponseBody> Function(RequestOptions options) handler;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) => handler(options);

  @override
  void close({bool force = false}) {}
}

class _StubAuthRepository implements AuthRepository {
  _StubAuthRepository({this.initialSession});

  AuthSession? initialSession;

  @override
  Future<AuthUser> getCurrentUser() async => initialSession!.user;

  @override
  Future<AuthSession> login(
    String email,
    String password, {
    String? deviceName,
  }) async {
    initialSession = const AuthSession(
      token: 'fresh_token',
      tokenType: 'Bearer',
      user: AuthUser(
        id: 'u-1',
        name: 'Budi',
        email: 'budi@gtd.com',
        roles: ['field-worker'],
        status: 'active',
      ),
    );
    return initialSession!;
  }

  @override
  Future<void> logout() async {
    initialSession = null;
  }

  @override
  Future<AuthSession?> restoreSession() async => initialSession;
}

class _RecordingMasterDataRepository implements MasterDataRepository {
  int syncCallCount = 0;
  List<MasterBarge> barges = const [];
  Object? errorOnSync;

  @override
  Future<void> syncMasterData() async {
    syncCallCount++;
    if (errorOnSync != null) throw errorOnSync!;
    barges = const [
      MasterBarge(id: '1', name: 'TB. Nusantara 01', capacityTon: 5000),
    ];
  }

  @override
  Future<List<MasterBarge>> getBarges() async => barges;

  @override
  Future<List<MasterBerth>> getBerths() async => const [];

  @override
  Future<List<MasterDriver>> getDrivers() async => const [];

  @override
  Future<List<MasterStorageLocation>> getStorageLocations() async => const [];

  @override
  Future<List<MasterTruck>> getTrucks() async => const [];
}

ResponseBody _jsonResponse(dynamic data, {int statusCode = 200}) {
  return ResponseBody.fromString(
    jsonEncode({
      'success': statusCode >= 200 && statusCode < 300,
      'message': 'ok',
      'data': data,
    }),
    statusCode,
    headers: {
      'content-type': ['application/json'],
    },
  );
}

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

    test('4. syncMasterData pulls all 5 endpoints, saves active entities, and prunes removed records', () async {
      final now = DateTime.now().toUtc().toIso8601String();
      await db.masterEntitiesDao.upsertEntities([
        MasterEntitiesTableCompanion(
          type: const Value('barge'),
          id: const Value('stale-barge-99'),
          name: const Value('BG. LAMA 99'),
          status: const Value('active'),
          syncedAt: Value(now),
        ),
      ]);

      final dio = Dio(BaseOptions(baseUrl: 'http://localhost'));
      dio.httpClientAdapter = _TestHttpAdapter((options) async {
        switch (options.path) {
          case '/api/v1/master/barges':
            return _jsonResponse([
              {
                'id': 7,
                'name': 'BG. Kalimantan 07',
                'call_sign': 'KL-07',
                'capacity_ton': 4500,
              },
            ]);
          case '/api/v1/master/trucks':
            return _jsonResponse({
              'data': [
                {
                  'id': 12,
                  'license_plate': 'KT 8899 GTD',
                  'vendor_name': 'PT Angkut Maju',
                },
              ],
            });
          case '/api/v1/master/berths':
            return _jsonResponse([
              {
                'id': 3,
                'name': 'Dermaga Balikpapan 02',
                'port_name': 'Pelabuhan Semayang',
              },
            ]);
          case '/api/v1/master/storage-locations':
            return _jsonResponse([
              {
                'id': 5,
                'name': 'Stockpile Zona C',
                'area_code': 'AREA-C',
              },
            ]);
          case '/api/v1/master/drivers':
            return _jsonResponse([
              {
                'id': 21,
                'name': 'Hendra Wijaya',
                'license_number': 'SIM-B2-1122',
              },
            ]);
          default:
            return _jsonResponse({'message': 'Not found'}, statusCode: 404);
        }
      });

      final syncedRepo = OfflineMasterDataRepository(
        db: db,
        apiClient: ApiClient(
          baseUrl: 'http://localhost',
          dio: dio,
          initialToken: 'tok-master-1',
        ),
      );

      await syncedRepo.syncMasterData();

      final barges = await syncedRepo.getBarges();
      expect(barges.map((b) => b.id).toList(), equals(['7']));
      expect(barges.single.name, equals('BG. Kalimantan 07'));
      expect(barges.single.callSign, equals('KL-07'));
      expect(barges.single.capacityTon, equals(4500.0));

      final trucks = await syncedRepo.getTrucks();
      expect(trucks.single.id, equals('12'));
      expect(trucks.single.licensePlate, equals('KT 8899 GTD'));
      expect(trucks.single.vendorName, equals('PT Angkut Maju'));

      final berths = await syncedRepo.getBerths();
      expect(berths.single.id, equals('3'));
      expect(berths.single.name, equals('Dermaga Balikpapan 02'));

      final storages = await syncedRepo.getStorageLocations();
      expect(storages.single.id, equals('5'));
      expect(storages.single.name, equals('Stockpile Zona C'));

      final drivers = await syncedRepo.getDrivers();
      expect(drivers.single.id, equals('21'));
      expect(drivers.single.name, equals('Hendra Wijaya'));
      expect(drivers.single.licenseNumber, equals('SIM-B2-1122'));
    });

    test('5. syncMasterData commits successful endpoints, preserves failed cache, and rethrows error', () async {
      final now = DateTime.now().toUtc().toIso8601String();
      await db.masterEntitiesDao.upsertEntities([
        MasterEntitiesTableCompanion(
          type: const Value('truck'),
          id: const Value('truck-cached-1'),
          name: const Value('KT 1111 OLD'),
          code: const Value('Vendor Lama'),
          status: const Value('active'),
          syncedAt: Value(now),
        ),
      ]);

      final dio = Dio(BaseOptions(baseUrl: 'http://localhost'));
      dio.httpClientAdapter = _TestHttpAdapter((options) async {
        if (options.path == '/api/v1/master/barges') {
          return _jsonResponse([
            {'id': 1, 'name': 'BG. Sukses 01', 'call_sign': 'SKS-01'},
          ]);
        }
        if (options.path == '/api/v1/master/trucks') {
          return ResponseBody.fromString(
            jsonEncode({'success': false, 'message': 'Server truck error'}),
            500,
            headers: {
              'content-type': ['application/json'],
            },
          );
        }
        return _jsonResponse([]);
      });

      final syncedRepo = OfflineMasterDataRepository(
        db: db,
        apiClient: ApiClient(
          baseUrl: 'http://localhost',
          dio: dio,
          initialToken: 'tok-partial',
        ),
      );

      await expectLater(
        syncedRepo.syncMasterData(),
        throwsA(isA<ApiException>()),
      );

      final barges = await syncedRepo.getBarges();
      expect(barges.single.id, equals('1'));
      expect(barges.single.name, equals('BG. Sukses 01'));

      final trucks = await syncedRepo.getTrucks();
      expect(trucks.single.id, equals('truck-cached-1'));
      expect(trucks.single.licensePlate, equals('KT 1111 OLD'));
    });

    test('6. syncMasterData coalesces concurrent calls and skips unauthenticated requests', () async {
      var requestCount = 0;
      final dio = Dio(BaseOptions(baseUrl: 'http://localhost'));
      final gate = Completer<void>();

      dio.httpClientAdapter = _TestHttpAdapter((options) async {
        requestCount++;
        if (options.path == '/api/v1/master/barges') {
          await gate.future;
          return _jsonResponse([
            {'id': 10, 'name': 'BG. Concurrent 10'},
          ]);
        }
        return _jsonResponse([]);
      });

      final unauthenticatedRepo = OfflineMasterDataRepository(
        db: db,
        apiClient: ApiClient(baseUrl: 'http://localhost', dio: dio),
      );
      await unauthenticatedRepo.syncMasterData();
      expect(requestCount, equals(0));

      final authenticatedRepo = OfflineMasterDataRepository(
        db: db,
        apiClient: ApiClient(
          baseUrl: 'http://localhost',
          dio: dio,
          initialToken: 'tok-concurrent',
        ),
      );

      final futureA = authenticatedRepo.syncMasterData();
      final futureB = authenticatedRepo.syncMasterData();
      await Future<void>.delayed(Duration.zero);
      gate.complete();
      await Future.wait([futureA, futureB]);

      expect(requestCount, equals(5));
      expect((await authenticatedRepo.getBarges()).single.id, equals('10'));
    });
  });

  group('MasterData Providers & Sync Coordinator Tests', () {
    test('7. masterBargesProvider auto-syncs once when SQLite cache starts empty', () async {
      final recordingRepo = _RecordingMasterDataRepository();
      final container = ProviderContainer(
        overrides: [
          masterDataRepositoryProvider.overrideWithValue(recordingRepo),
        ],
      );
      addTearDown(container.dispose);

      final barges = await container.read(masterBargesProvider.future);
      expect(recordingRepo.syncCallCount, equals(1));
      expect(barges.single.name, equals('TB. Nusantara 01'));

      // Reading again from warmed cache should not trigger another sync.
      container.invalidate(masterBargesProvider);
      final cachedBarges = await container.read(masterBargesProvider.future);
      expect(recordingRepo.syncCallCount, equals(1));
      expect(cachedBarges.single.name, equals('TB. Nusantara 01'));
    });

    test('8. masterDataSyncCoordinatorProvider auto-syncs after login while online', () async {
      final connectivity = InMemoryConnectivitySource(
        initialStatus: ConnectivityStatus.online,
      );
      addTearDown(connectivity.dispose);

      final stubAuth = _StubAuthRepository(initialSession: null);
      final recordingRepo = _RecordingMasterDataRepository();

      final container = ProviderContainer(
        overrides: [
          appDatabaseProvider.overrideWithValue(db),
          connectivitySourceProvider.overrideWithValue(connectivity),
          authRepositoryProvider.overrideWithValue(stubAuth),
          masterDataRepositoryProvider.overrideWithValue(recordingRepo),
          syncStateProvider.overrideWith((ref) => const Stream.empty()),
        ],
      );
      addTearDown(container.dispose);

      container.read(masterDataSyncCoordinatorProvider);
      await Future<void>.delayed(const Duration(milliseconds: 20));
      expect(recordingRepo.syncCallCount, equals(0));

      await container
          .read(globalAuthProvider.notifier)
          .login('budi@gtd.com', 'secret');
      await Future<void>.delayed(const Duration(milliseconds: 20));

      expect(recordingRepo.syncCallCount, equals(1));
    });
  });
}
