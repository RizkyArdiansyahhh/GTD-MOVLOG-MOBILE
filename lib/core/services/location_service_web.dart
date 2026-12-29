import 'dart:async';
import 'dart:js_interop';

import 'package:web/web.dart' as web;

import 'location_service.dart';

Future<LocationResult> fetchCurrentCoordinates({
  Duration timeout = const Duration(seconds: 10),
}) async {
  final completer = Completer<LocationResult>();

  try {
    final geolocation = web.window.navigator.geolocation;

    void onSuccess(web.GeolocationPosition pos) {
      if (!completer.isCompleted) {
        completer.complete(
          LocationResult(
            latitude: pos.coords.latitude.toDouble(),
            longitude: pos.coords.longitude.toDouble(),
          ),
        );
      }
    }

    void onError(web.GeolocationPositionError err) {
      if (!completer.isCompleted) {
        final msg = switch (err.code) {
          1 => 'Izin akses lokasi ditolak di browser. Aktifkan izin lokasi untuk situs ini.',
          2 => 'Posisi GPS perangkat tidak tersedia saat ini.',
          3 => 'Waktu pengambilan lokasi GPS habis. Coba lagi.',
          _ => 'Koordinat GPS belum tersedia.',
        };
        completer.complete(LocationResult(errorMessage: msg));
      }
    }

    geolocation.getCurrentPosition(
      onSuccess.toJS,
      onError.toJS,
      web.PositionOptions(
        enableHighAccuracy: true,
        timeout: timeout.inMilliseconds,
        maximumAge: 30000,
      ),
    );
  } catch (_) {
    if (!completer.isCompleted) {
      completer.complete(
        const LocationResult(
          errorMessage:
              'Browser tidak mendukung Geolocation API atau konteks tidak aman (non-HTTPS).',
        ),
      );
    }
  }

  return completer.future.timeout(
    timeout + const Duration(seconds: 2),
    onTimeout: () => const LocationResult(
      errorMessage: 'Waktu pengambilan lokasi GPS habis. Coba lagi.',
    ),
  );
}
