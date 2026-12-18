import 'package:flutter_test/flutter_test.dart';
import 'package:luminusa/models/teacher.dart';
import 'package:luminusa/repositories/teacher_repository.dart';
import 'package:luminusa/services/location_service.dart';

void main() {
  final repository = TeacherRepository();

  test('sortByDistance puts the nearest teacher first', () {
    final teachers = <Teacher>[
      const Teacher(
        id: 'far',
        fullName: 'Pengajar Jauh',
        subjects: <String>[],
        latitude: 0,
        longitude: 0.05,
      ),
      const Teacher(
        id: 'near',
        fullName: 'Pengajar Dekat',
        subjects: <String>[],
        latitude: 0,
        longitude: 0.01,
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

  test('sortByDistance skips teachers without coordinates', () {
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

    expect(sorted.map((teacher) => teacher.id), <String>['located']);
  });

  test(
    'sortByDistance includes the 10 km boundary and excludes farther teachers',
    () {
      final repository = TeacherRepository(
        locationService: _BoundaryLocationService(),
      );
      final teachers = <Teacher>[
        const Teacher(
          id: 'outside',
          fullName: 'Di luar radius',
          subjects: <String>[],
          latitude: 0,
          longitude: 2,
        ),
        const Teacher(
          id: 'boundary',
          fullName: 'Batas radius',
          subjects: <String>[],
          latitude: 0,
          longitude: 1,
        ),
        const Teacher(
          id: 'unknown',
          fullName: 'Tanpa koordinat',
          subjects: <String>[],
        ),
      ];

      final sorted = repository.sortByDistance(
        teachers,
        latitude: 0,
        longitude: 0,
      );

      expect(sorted.map((teacher) => teacher.id), <String>['boundary']);
    },
  );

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

  test('filterAvailableTeachers matches weekday and time range', () {
    final teachers = <Teacher>[
      for (final id in <String>[
        'available',
        'starts-now',
        'starts-later',
        'ends-now',
        'wrong-day',
        'disabled',
      ])
        Teacher(id: id, fullName: id, subjects: const <String>[]),
    ];

    final filtered = repository.filterAvailableTeachers(
      teachers: teachers,
      availableAt: DateTime(2026, 12, 20, 10, 30),
      availabilityRows: <Map<String, dynamic>>[
        _availabilityRow('available', start: '10:00:00', end: '11:00:00'),
        _availabilityRow('starts-now', start: '10:30:00', end: '11:00:00'),
        _availabilityRow('starts-later', start: '10:31:00', end: '11:00:00'),
        _availabilityRow('ends-now', start: '09:00:00', end: '10:30:00'),
        _availabilityRow(
          'wrong-day',
          start: '10:00:00',
          end: '11:00:00',
          dayOfWeek: 6,
        ),
        _availabilityRow(
          'disabled',
          start: '10:00:00',
          end: '11:00:00',
          isAvailable: false,
        ),
      ],
    );

    expect(filtered.map((teacher) => teacher.id), <String>[
      'available',
      'starts-now',
    ]);
  });
}

class _BoundaryLocationService extends LocationService {
  @override
  double distanceInMeters({
    required double startLatitude,
    required double startLongitude,
    required double endLatitude,
    required double endLongitude,
  }) => endLongitude == 1 ? 10000 : 10000.01;
}

Map<String, dynamic> _availabilityRow(
  String teacherId, {
  required String start,
  required String end,
  int dayOfWeek = 0,
  bool isAvailable = true,
}) => <String, dynamic>{
  'teacher_id': teacherId,
  'day_of_week': dayOfWeek,
  'start_time': start,
  'end_time': end,
  'is_available': isAvailable,
};
