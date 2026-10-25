class MasterBarge {
  const MasterBarge({
    required this.id,
    required this.name,
    this.capacityTon,
    this.callSign,
  });

  final String id;
  final String name;
  final double? capacityTon;
  final String? callSign;

  factory MasterBarge.fromMap(Map<String, dynamic> map) {
    return MasterBarge(
      id: map['id'].toString(),
      name: map['name']?.toString() ?? '',
      capacityTon: map['capacity_ton'] != null
          ? double.tryParse(map['capacity_ton'].toString())
          : null,
      callSign: map['call_sign']?.toString(),
    );
  }
}

class MasterTruck {
  const MasterTruck({
    required this.id,
    required this.licensePlate,
    this.vendorName,
    this.brandModel,
    this.capacityTon,
  });

  final String id;
  final String licensePlate;
  final String? vendorName;
  final String? brandModel;
  final double? capacityTon;

  factory MasterTruck.fromMap(Map<String, dynamic> map) {
    return MasterTruck(
      id: map['id'].toString(),
      licensePlate: map['license_plate']?.toString() ?? '',
      vendorName: map['vendor_name']?.toString(),
      brandModel: map['brand_model']?.toString(),
      capacityTon: map['capacity_ton'] != null
          ? double.tryParse(map['capacity_ton'].toString())
          : null,
    );
  }
}

class MasterBerth {
  const MasterBerth({
    required this.id,
    required this.name,
    this.portName,
  });

  final String id;
  final String name;
  final String? portName;

  factory MasterBerth.fromMap(Map<String, dynamic> map) {
    return MasterBerth(
      id: map['id'].toString(),
      name: map['name']?.toString() ?? '',
      portName: map['port_name']?.toString(),
    );
  }
}

class MasterStorageLocation {
  const MasterStorageLocation({
    required this.id,
    required this.name,
    this.areaCode,
  });

  final String id;
  final String name;
  final String? areaCode;

  factory MasterStorageLocation.fromMap(Map<String, dynamic> map) {
    return MasterStorageLocation(
      id: map['id'].toString(),
      name: map['name']?.toString() ?? '',
      areaCode: map['area_code']?.toString(),
    );
  }
}

class MasterDriver {
  const MasterDriver({
    required this.id,
    required this.name,
    this.phone,
    this.licenseNumber,
  });

  final String id;
  final String name;
  final String? phone;
  final String? licenseNumber;

  factory MasterDriver.fromMap(Map<String, dynamic> map) {
    return MasterDriver(
      id: map['id'].toString(),
      name: map['name']?.toString() ?? '',
      phone: map['phone']?.toString(),
      licenseNumber: map['license_number']?.toString(),
    );
  }
}
