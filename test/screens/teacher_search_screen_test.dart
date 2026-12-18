import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:geolocator/geolocator.dart';
import 'package:luminusa/models/app_failure.dart';
import 'package:luminusa/models/teacher.dart';
import 'package:luminusa/providers/teacher_search_provider.dart';
import 'package:luminusa/repositories/teacher_repository.dart';
import 'package:luminusa/screens/search/teacher_search_screen.dart';
import 'package:luminusa/screens/teacher_detail/teacher_detail_screen.dart';
import 'package:luminusa/services/location_service.dart';

void main() {
  testWidgets('search screen shows teacher results and search controls', (
    tester,
  ) async {
    final repository = _FakeTeacherRepository(
      teachers: <Teacher>[
        const Teacher(
          id: 'teacher-1',
          fullName: 'Ayu Pengajar',
          subjects: <String>['Matematika'],
          hourlyRate: 50000,
        ),
      ],
    );

    await tester.pumpWidget(
      MaterialApp(home: TeacherSearchScreen(repository: repository)),
    );
    await tester.pumpAndSettle();

    expect(find.text('Mata pelajaran'), findsOneWidget);
    expect(find.text('Pilih jadwal'), findsOneWidget);
    expect(find.text('Urutkan terdekat'), findsOneWidget);
    expect(find.text('Ayu Pengajar'), findsOneWidget);
    expect(find.text('Mapel: Matematika'), findsOneWidget);
  });

  testWidgets('search screen presents an empty state when no teacher matches', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: TeacherSearchScreen(
          repository: _FakeTeacherRepository(teachers: const <Teacher>[]),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Pengajar belum ditemukan'), findsOneWidget);
    expect(
      find.text('Coba ubah mata pelajaran atau jadwal yang dipilih.'),
      findsOneWidget,
    );
  });

  testWidgets('search screen presents an error state with retry', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: TeacherSearchScreen(
          repository: _FakeTeacherRepository(
            failure: const AppFailure('Koneksi terputus.'),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Koneksi terputus.'), findsOneWidget);
    expect(find.text('Coba lagi'), findsOneWidget);
  });

  testWidgets('nearest sorting applies the subject currently in the field', (
    tester,
  ) async {
    final repository = _FakeTeacherRepository();
    await tester.pumpWidget(
      MaterialApp(
        home: TeacherSearchScreen(
          repository: repository,
          locationService: _FakeLocationService(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField), 'IPA');
    await tester.tap(find.text('Urutkan terdekat'));
    await tester.pumpAndSettle();

    expect(repository.requestedSubject, 'IPA');
    expect(repository.requestedLatitude, -8.112);
    expect(repository.requestedLongitude, 115.089);
  });

  testWidgets('nearest GPS results show meter and kilometer labels', (
    tester,
  ) async {
    final repository = _FakeTeacherRepository(
      teachers: const <Teacher>[
        Teacher(
          id: 'near',
          fullName: 'Pengajar Dekat',
          subjects: <String>[],
          latitude: -8.112,
          longitude: 115.089,
        ),
        Teacher(
          id: 'farther',
          fullName: 'Pengajar Sedikit Jauh',
          subjects: <String>[],
          latitude: -8.112,
          longitude: 115.099,
        ),
      ],
    );
    await tester.pumpWidget(
      MaterialApp(
        home: TeacherSearchScreen(
          repository: repository,
          locationService: _FakeLocationService(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Urutkan terdekat'));
    await tester.pumpAndSettle();

    expect(find.text('Jarak: 0 m'), findsOneWidget);
    expect(find.text('Jarak: 1,1 km'), findsOneWidget);
  });

  testWidgets('nearest search shows a GPS error when location is disabled', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: TeacherSearchScreen(
          repository: _FakeTeacherRepository(),
          locationService: _FakeLocationService(
            failure: const AppFailure('Layanan lokasi perangkat belum aktif.'),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Urutkan terdekat'));
    await tester.pumpAndSettle();

    expect(find.text('Layanan lokasi perangkat belum aktif.'), findsOneWidget);
  });

  testWidgets('nearest search explains when no valid teacher is within 10 km', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: TeacherSearchScreen(
          repository: _FakeTeacherRepository(),
          locationService: _FakeLocationService(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Urutkan terdekat'));
    await tester.pumpAndSettle();

    expect(
      find.text('Belum ada pengajar berkoordinat valid dalam radius 10 km.'),
      findsOneWidget,
    );
  });

  testWidgets('tapping a teacher opens its detail screen', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: TeacherSearchScreen(
          repository: _FakeTeacherRepository(
            teachers: const <Teacher>[
              Teacher(
                id: 'teacher-1',
                fullName: 'Ayu Pengajar',
                subjects: <String>['Matematika'],
                bio: 'Sabar mendampingi belajar.',
              ),
            ],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Ayu Pengajar'));
    await tester.pumpAndSettle();

    expect(find.byType(TeacherDetailScreen), findsOneWidget);
    expect(find.text('Detail pengajar'), findsOneWidget);
    expect(find.text('Sabar mendampingi belajar.'), findsOneWidget);
  });

  test(
    'provider forwards subject and schedule filters to the repository',
    () async {
      final repository = _FakeTeacherRepository();
      final provider = TeacherSearchProvider(repository: repository);
      final schedule = DateTime(2026, 12, 20, 10);
      provider.setSubject('Matematika');
      provider.setAvailableAt(schedule);

      await provider.search();

      expect(repository.requestedSubject, 'Matematika');
      expect(repository.requestedSchedule, schedule);
      expect(repository.requestedLatitude, isNull);
      expect(repository.requestedLongitude, isNull);
    },
  );

  test(
    'provider supplies current coordinates for nearest-first results',
    () async {
      final repository = _FakeTeacherRepository();
      final locationService = _FakeLocationService();
      final provider = TeacherSearchProvider(
        repository: repository,
        locationService: locationService,
      );

      await provider.search(nearestFirst: true);

      expect(provider.sortNearestFirst, isTrue);
      expect(locationService.positionRequests, 1);
      expect(repository.requestedLatitude, -8.112);
      expect(repository.requestedLongitude, 115.089);
    },
  );
}

class _FakeTeacherRepository extends TeacherRepository {
  _FakeTeacherRepository({this.teachers = const <Teacher>[], this.failure});

  final List<Teacher> teachers;
  final Object? failure;
  String? requestedSubject;
  DateTime? requestedSchedule;
  double? requestedLatitude;
  double? requestedLongitude;

  @override
  Future<List<Teacher>> fetchTeachers({
    String? subject,
    DateTime? availableAt,
    double? originLatitude,
    double? originLongitude,
  }) async {
    requestedSubject = subject;
    requestedSchedule = availableAt;
    requestedLatitude = originLatitude;
    requestedLongitude = originLongitude;
    if (failure != null) throw failure!;
    if (originLatitude != null && originLongitude != null) {
      return sortByDistance(
        teachers,
        latitude: originLatitude,
        longitude: originLongitude,
      );
    }
    return teachers;
  }
}

class _FakeLocationService extends LocationService {
  _FakeLocationService({this.failure});

  final Object? failure;
  int positionRequests = 0;

  @override
  Future<Position> getCurrentPosition() async {
    positionRequests++;
    if (failure != null) throw failure!;
    return Position(
      latitude: -8.112,
      longitude: 115.089,
      timestamp: DateTime(2026, 12, 18),
      accuracy: 3,
      altitude: 0,
      altitudeAccuracy: 1,
      heading: 0,
      headingAccuracy: 1,
      speed: 0,
      speedAccuracy: 1,
      isMocked: true,
    );
  }
}
