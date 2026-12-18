import 'dart:async';

import 'package:geolocator/geolocator.dart';

import '../models/app_failure.dart';

abstract interface class LocationSource {
  Future<bool> isLocationServiceEnabled();
  Future<LocationPermission> checkPermission();
  Future<LocationPermission> requestPermission();
  Future<Position> getCurrentPosition();
}

class _GeolocatorLocationSource implements LocationSource {
  @override
  Future<bool> isLocationServiceEnabled() =>
      Geolocator.isLocationServiceEnabled();

  @override
  Future<LocationPermission> checkPermission() => Geolocator.checkPermission();

  @override
  Future<LocationPermission> requestPermission() =>
      Geolocator.requestPermission();

  @override
  Future<Position> getCurrentPosition() => Geolocator.getCurrentPosition(
    locationSettings: const LocationSettings(
      accuracy: LocationAccuracy.high,
      timeLimit: Duration(seconds: 15),
    ),
  );
}

/// Meminta lokasi saat aplikasi digunakan dan menghitung jarak pengajar.
class LocationService {
  LocationService({LocationSource? source})
    : _source = source ?? _GeolocatorLocationSource();

  static const double maximumSearchDistanceMeters = 10000;

  final LocationSource _source;

  Future<Position> getCurrentPosition() async {
    try {
      if (!await _source.isLocationServiceEnabled()) {
        throw const AppFailure(
          'Layanan lokasi perangkat belum aktif.',
          code: 'location_service_disabled',
        );
      }

      var permission = await _source.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await _source.requestPermission();
      }
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever ||
          permission == LocationPermission.unableToDetermine) {
        throw const AppFailure(
          'Izin lokasi diperlukan untuk menemukan pengajar terdekat.',
          code: 'location_permission_denied',
        );
      }

      return await _source.getCurrentPosition();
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
    if (!hasValidCoordinates(startLatitude, startLongitude) ||
        !hasValidCoordinates(endLatitude, endLongitude)) {
      throw ArgumentError('Koordinat lokasi tidak valid.');
    }

    return Geolocator.distanceBetween(
      startLatitude,
      startLongitude,
      endLatitude,
      endLongitude,
    );
  }

  bool hasValidCoordinates(double latitude, double longitude) {
    return latitude.isFinite &&
        longitude.isFinite &&
        latitude.abs() <= 90 &&
        longitude.abs() <= 180;
  }
}
