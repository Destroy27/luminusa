import 'dart:async';

import 'package:geolocator/geolocator.dart';

import '../models/app_failure.dart';

/// Meminta lokasi saat aplikasi digunakan dan menghitung jarak pengajar.
class LocationService {
  Future<Position> getCurrentPosition() async {
    try {
      if (!await Geolocator.isLocationServiceEnabled()) {
        throw const AppFailure(
          'Layanan lokasi perangkat belum aktif.',
          code: 'location_service_disabled',
        );
      }

      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever ||
          permission == LocationPermission.unableToDetermine) {
        throw const AppFailure(
          'Izin lokasi diperlukan untuk menemukan pengajar terdekat.',
          code: 'location_permission_denied',
        );
      }

      return await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 15),
        ),
      );
    } on AppFailure {
      rethrow;
    } on TimeoutException {
      throw const AppFailure(
        'Lokasi perangkat belum ditemukan. Coba lagi di area terbuka.',
        code: 'location_timeout',
      );
    } catch (_) {
      throw const AppFailure(
        'Lokasi gagal diperoleh. Periksa izin dan pengaturan lokasi perangkat.',
        code: 'location_unavailable',
      );
    }
  }

  double distanceInMeters({
    required double startLatitude,
    required double startLongitude,
    required double endLatitude,
    required double endLongitude,
  }) {
    final coordinates = <double>[
      startLatitude,
      startLongitude,
      endLatitude,
      endLongitude,
    ];
    if (coordinates.any((coordinate) => !coordinate.isFinite) ||
        startLatitude.abs() > 90 ||
        endLatitude.abs() > 90 ||
        startLongitude.abs() > 180 ||
        endLongitude.abs() > 180) {
      throw ArgumentError('Koordinat lokasi tidak valid.');
    }

    return Geolocator.distanceBetween(
      startLatitude,
      startLongitude,
      endLatitude,
      endLongitude,
    );
  }
}
