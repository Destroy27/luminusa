import 'package:geolocator/geolocator.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:luminusa/models/app_failure.dart';
import 'package:luminusa/services/location_service.dart';

void main() {
  final service = LocationService();

  test('distanceInMeters returns zero for identical coordinates', () {
    expect(
      service.distanceInMeters(
        startLatitude: -8.112,
        startLongitude: 115.089,
        endLatitude: -8.112,
        endLongitude: 115.089,
      ),
      0,
    );
  });

  test('distanceInMeters calculates a known one-degree distance', () {
    expect(
      service.distanceInMeters(
        startLatitude: 0,
        startLongitude: 0,
        endLatitude: 0,
        endLongitude: 1,
      ),
      closeTo(111319, 10),
    );
  });

  test('distanceInMeters rejects coordinates outside valid ranges', () {
    expect(
      () => service.distanceInMeters(
        startLatitude: 91,
        startLongitude: 0,
        endLatitude: 0,
        endLongitude: 0,
      ),
      throwsArgumentError,
    );
  });

  test('getCurrentPosition reports disabled GPS', () async {
    final service = LocationService(
      source: _FakeLocationSource(serviceEnabled: false),
    );

    await expectLater(
      service.getCurrentPosition(),
      throwsA(
        isA<AppFailure>().having(
          (failure) => failure.code,
          'code',
          'location_service_disabled',
        ),
      ),
    );
  });

  test('getCurrentPosition reports denied permission', () async {
    final service = LocationService(
      source: _FakeLocationSource(permission: LocationPermission.denied),
    );

    await expectLater(
      service.getCurrentPosition(),
      throwsA(
        isA<AppFailure>().having(
          (failure) => failure.code,
          'code',
          'location_permission_denied',
        ),
      ),
    );
  });
}

class _FakeLocationSource implements LocationSource {
  _FakeLocationSource({
    this.serviceEnabled = true,
    this.permission = LocationPermission.whileInUse,
  });

  final bool serviceEnabled;
  final LocationPermission permission;

  @override
  Future<bool> isLocationServiceEnabled() async => serviceEnabled;

  @override
  Future<LocationPermission> checkPermission() async => permission;

  @override
  Future<LocationPermission> requestPermission() async => permission;

  @override
  Future<Position> getCurrentPosition() async => throw UnimplementedError();
}
