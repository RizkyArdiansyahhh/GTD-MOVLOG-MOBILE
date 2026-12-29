import 'location_service_io.dart'
    if (dart.library.js_interop) 'location_service_web.dart' as platform;

class LocationResult {
  const LocationResult({
    this.latitude,
    this.longitude,
    this.errorMessage,
  });

  final double? latitude;
  final double? longitude;
  final String? errorMessage;

  bool get hasCoordinates => latitude != null && longitude != null;
}

/// Fetches device GPS coordinates across Web (Geolocation API) and Mobile (MethodChannel).
class LocationService {
  const LocationService._();

  static Future<LocationResult> getCurrentCoordinates({
    Duration timeout = const Duration(seconds: 10),
  }) {
    return platform.fetchCurrentCoordinates(timeout: timeout);
  }
}
