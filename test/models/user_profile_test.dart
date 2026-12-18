import 'package:flutter_test/flutter_test.dart';
import 'package:luminusa/models/user_profile.dart';
import 'package:luminusa/models/user_role.dart';

void main() {
  test('teacher profile payload includes GPS coordinates', () {
    const profile = UserProfile(
      id: 'teacher-1',
      email: 'teacher@example.test',
      fullName: 'Pengajar',
      role: UserRole.pengajar,
      locationName: 'GPS -8.11200, 115.08900',
      latitude: -8.112,
      longitude: 115.089,
    );

    final payload = profile.toTeacherProfileMap();

    expect(payload['location_name'], 'GPS -8.11200, 115.08900');
    expect(payload['latitude'], -8.112);
    expect(payload['longitude'], 115.089);
  });
}
