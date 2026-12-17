import 'package:flutter_test/flutter_test.dart';
import 'package:luminusa/models/teacher.dart';
import 'package:luminusa/repositories/teacher_repository.dart';

void main() {
  final repository = TeacherRepository();

  test('sortByDistance puts the nearest teacher first', () {
    final teachers = <Teacher>[
      const Teacher(
        id: 'far',
        fullName: 'Pengajar Jauh',
        subjects: <String>[],
        latitude: 0,
        longitude: 1,
      ),
      const Teacher(
        id: 'near',
        fullName: 'Pengajar Dekat',
        subjects: <String>[],
        latitude: 0,
        longitude: 0.1,
      ),
    ];

    final sorted = repository.sortByDistance(
      teachers,
      latitude: 0,
      longitude: 0,
    );

    expect(sorted.map((teacher) => teacher.id), <String>['near', 'far']);
    expect(teachers.first.id, 'far');
  });

  test('sortByDistance leaves teachers without coordinates at the end', () {
    final teachers = <Teacher>[
      const Teacher(
        id: 'unknown',
        fullName: 'Tanpa Lokasi',
        subjects: <String>[],
      ),
      const Teacher(
        id: 'located',
        fullName: 'Berkoordinat',
        subjects: <String>[],
        latitude: -8.112,
        longitude: 115.089,
      ),
    ];

    final sorted = repository.sortByDistance(
      teachers,
      latitude: -8.113,
      longitude: 115.089,
    );

    expect(sorted.map((teacher) => teacher.id), <String>['located', 'unknown']);
  });

  test('sortByDistance rejects invalid origin coordinates', () {
    expect(
      () => repository.sortByDistance(
        const <Teacher>[],
        latitude: 91,
        longitude: 0,
      ),
      throwsArgumentError,
    );
  });
}
