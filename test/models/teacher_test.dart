import 'package:flutter_test/flutter_test.dart';
import 'package:luminusa/models/teacher.dart';

void main() {
  test('Teacher.fromMap reads the public verified-teacher fields', () {
    final teacher = Teacher.fromMap(<String, dynamic>{
      'id': 'teacher-1',
      'full_name': '  Gede Pasek  ',
      'photo_url': 'https://example.test/photo.jpg',
      'bio': 'Belajar dengan menyenangkan',
      'subjects': <dynamic>[' Matematika ', 'IPA', ''],
      'hourly_rate': 50000,
      'location_name': 'Singaraja',
      'latitude': -8.112,
      'longitude': 115.089,
    });

    expect(teacher.id, 'teacher-1');
    expect(teacher.fullName, '  Gede Pasek  ');
    expect(teacher.subjects, <String>['Matematika', 'IPA']);
    expect(teacher.hourlyRate, 50000);
    expect(teacher.latitude, -8.112);
    expect(teacher.longitude, 115.089);
  });

  test('Teacher.fromMap tolerates absent optional values', () {
    final teacher = Teacher.fromMap(<String, dynamic>{
      'id': 'teacher-2',
      'full_name': 'Nova',
      'subjects': null,
    });

    expect(teacher.subjects, isEmpty);
    expect(teacher.photoUrl, isNull);
    expect(teacher.hourlyRate, isNull);
    expect(teacher.locationName, isNull);
  });
}
