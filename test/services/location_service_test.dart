import 'package:flutter_test/flutter_test.dart';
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
}
