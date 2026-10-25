import '../../domain/entities/master_entities.dart';
import 'master_data_repository.dart';

class MockMasterDataRepository implements MasterDataRepository {
  MockMasterDataRepository({
    List<MasterBarge>? barges,
    List<MasterTruck>? trucks,
    List<MasterBerth>? berths,
    List<MasterStorageLocation>? storageLocations,
    List<MasterDriver>? drivers,
  })  : _barges = barges ??
            [
              const MasterBarge(
                id: 'barge-001',
                name: 'Tongkang 2',
                capacityTon: 5000,
                callSign: 'TK-02',
              ),
              const MasterBarge(
                id: 'barge-002',
                name: 'Tongkang Sukses 01',
                capacityTon: 3500,
                callSign: 'TK-01',
              ),
            ],
        _trucks = trucks ??
            [
              const MasterTruck(
                id: 'truck-001',
                licensePlate: 'B 9123 GTD',
                vendorName: 'PT Samudera Logistik',
                capacityTon: 20,
              ),
              const MasterTruck(
                id: 'truck-002',
                licensePlate: 'B 9456 XYZ',
                vendorName: 'PT Mitra Transport',
                capacityTon: 25,
              ),
            ],
        _berths = berths ??
            [
              const MasterBerth(
                id: 'berth-001',
                name: 'Dermaga Semayang',
                portName: 'Pelabuhan Balikpapan',
              ),
              const MasterBerth(
                id: 'berth-002',
                name: 'Dermaga Kariangau',
                portName: 'Pelabuhan Kariangau',
              ),
            ],
        _storageLocations = storageLocations ??
            [
              const MasterStorageLocation(
                id: 'storage-001',
                name: 'Lapangan Penumpukan Blok C',
                areaCode: 'YARD-C',
              ),
              const MasterStorageLocation(
                id: 'storage-002',
                name: 'Warehouse A1',
                areaCode: 'WH-A1',
              ),
            ],
        _drivers = drivers ??
            [
              const MasterDriver(
                id: 'driver-001',
                name: 'Joko Susanto',
                licenseNumber: 'SIM-B2-12345',
                phone: '08123456789',
              ),
              const MasterDriver(
                id: 'driver-002',
                name: 'Budi Santoso',
                licenseNumber: 'SIM-B2-67890',
                phone: '08129876543',
              ),
            ];

  final List<MasterBarge> _barges;
  final List<MasterTruck> _trucks;
  final List<MasterBerth> _berths;
  final List<MasterStorageLocation> _storageLocations;
  final List<MasterDriver> _drivers;

  @override
  Future<void> syncMasterData() async {}

  @override
  Future<List<MasterBarge>> getBarges() async => _barges;

  @override
  Future<List<MasterTruck>> getTrucks() async => _trucks;

  @override
  Future<List<MasterBerth>> getBerths() async => _berths;

  @override
  Future<List<MasterStorageLocation>> getStorageLocations() async =>
      _storageLocations;

  @override
  Future<List<MasterDriver>> getDrivers() async => _drivers;
}
