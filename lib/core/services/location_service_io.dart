import 'package:flutter/services.dart';

import 'location_service.dart';

const MethodChannel _locationChannel = MethodChannel('com.gtd.movlog/location');

Future<LocationResult> fetchCurrentCoordinates({
  Duration timeout = const Duration(seconds: 10),
}) async {
  try {
    final result = await _locationChannel
        .invokeMapMethod<String, dynamic>('getCurrentLocation')
        .timeout(timeout);
    final lat = (result?['latitude'] as num?)?.toDouble();
    final lng = (result?['longitude'] as num?)?.toDouble();
    if (lat != null && lng != null) {
      return LocationResult(latitude: lat, longitude: lng);
    }
    return LocationResult(
      errorMessage:
          result?['error']?.toString() ??
          'Koordinat GPS belum tersedia. Nyalakan GPS perangkat.',
    );
  } on MissingPluginException {
    return const LocationResult(
      errorMessage:
          'Layanan GPS native belum tersedia pada perangkat ini.',
    );
  } catch (_) {
    return const LocationResult(
      errorMessage:
          'Koordinat GPS belum tersedia. Pastikan izin lokasi & GPS perangkat aktif.',
    );
  }
}
