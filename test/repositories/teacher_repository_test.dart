import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:luminusa/models/teacher.dart';
import 'package:luminusa/repositories/teacher_repository.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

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

  group('fetchTeachers availability filter', () {
    late HttpServer server;
    late SupabaseClient client;
    late TeacherRepository remoteRepository;
    late List<Uri> requests;
    late List<Map<String, dynamic>> teacherRows;
    late List<Map<String, dynamic>> availabilityRows;

    setUp(() async {
      requests = <Uri>[];
      teacherRows = <Map<String, dynamic>>[];
      availabilityRows = <Map<String, dynamic>>[];
      server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      server.listen((request) async {
        requests.add(request.uri);
        final payload = request.uri.path.endsWith('/verified_teachers')
            ? teacherRows
            : request.uri.path.endsWith('/teacher_availabilities')
            ? availabilityRows
            : <Map<String, dynamic>>[];
        request.response
          ..statusCode = HttpStatus.ok
          ..headers.contentType = ContentType.json
          ..write(jsonEncode(payload));
        await request.response.close();
      });
      client = SupabaseClient(
        'http://127.0.0.1:${server.port}',
        'test-anon-key',
      );
      remoteRepository = TeacherRepository(client: client);
    });

    tearDown(() async {
      await client.dispose();
      await server.close(force: true);
    });

    test(
      'keeps only teachers covering the requested day and time slot',
      () async {
        teacherRows = <Map<String, dynamic>>[
          <String, dynamic>{
            'id': 'exact-start',
            'full_name': 'Ayu Mulai',
            'subjects': <String>['Matematika'],
          },
          <String, dynamic>{
            'id': 'inside',
            'full_name': 'Budi Dalam',
            'subjects': <String>['Matematika'],
          },
          <String, dynamic>{
            'id': 'at-end',
            'full_name': 'Citra Akhir',
            'subjects': <String>['Matematika'],
          },
          <String, dynamic>{
            'id': 'invalid-time',
            'full_name': 'Dina Tidak Valid',
            'subjects': <String>['Matematika'],
          },
          <String, dynamic>{
            'id': 'no-slot',
            'full_name': 'Eko Kosong',
            'subjects': <String>['Matematika'],
          },
        ];
        availabilityRows = <Map<String, dynamic>>[
          <String, dynamic>{
            'teacher_id': 'exact-start',
            'start_time': '10:00:00',
            'end_time': '12:00:00',
          },
          <String, dynamic>{
            'teacher_id': 'inside',
            'start_time': '09:00:00',
            'end_time': '11:00:00',
          },
          <String, dynamic>{
            'teacher_id': 'at-end',
            'start_time': '08:00:00',
            'end_time': '10:00:00',
          },
          <String, dynamic>{
            'teacher_id': 'invalid-time',
            'start_time': '25:00:00',
            'end_time': '26:00:00',
          },
        ];

        // 2026-12-20 is Sunday -> PostgreSQL day_of_week = 0.
        final results = await remoteRepository.fetchTeachers(
          availableAt: DateTime(2026, 12, 20, 10, 0),
        );

        expect(
          results.map((teacher) => teacher.id),
          <String>['exact-start', 'inside'],
        );
        final availabilityRequest = requests.singleWhere(
          (uri) => uri.path.endsWith('/teacher_availabilities'),
        );
        expect(availabilityRequest.queryParameters['day_of_week'], 'eq.0');
        expect(availabilityRequest.queryParameters['is_available'], 'eq.true');
      },
    );

    test('sorts schedule-filtered teachers by distance', () async {
      teacherRows = <Map<String, dynamic>>[
        <String, dynamic>{
          'id': 'far-available',
          'full_name': 'Jauh Tersedia',
          'subjects': <String>['IPA'],
          'latitude': 0.0,
          'longitude': 0.5,
        },
        <String, dynamic>{
          'id': 'nearest-unavailable',
          'full_name': 'Terdekat Tidak Tersedia',
          'subjects': <String>['IPA'],
          'latitude': 0.0,
          'longitude': 0.01,
        },
        <String, dynamic>{
          'id': 'near-available',
          'full_name': 'Dekat Tersedia',
          'subjects': <String>['IPA'],
          'latitude': 0.0,
          'longitude': 0.1,
        },
      ];
      availabilityRows = <Map<String, dynamic>>[
        <String, dynamic>{
          'teacher_id': 'far-available',
          'start_time': '15:00:00',
          'end_time': '17:00:00',
        },
        <String, dynamic>{
          'teacher_id': 'near-available',
          'start_time': '14:00:00',
          'end_time': '16:30:00',
        },
      ];

      // 2026-12-21 is Monday -> PostgreSQL day_of_week = 1.
      final results = await remoteRepository.fetchTeachers(
        availableAt: DateTime(2026, 12, 21, 15, 30),
        originLatitude: 0,
        originLongitude: 0,
      );

      expect(
        results.map((teacher) => teacher.id),
        <String>['near-available', 'far-available'],
      );
      final availabilityRequest = requests.singleWhere(
        (uri) => uri.path.endsWith('/teacher_availabilities'),
      );
      expect(availabilityRequest.queryParameters['day_of_week'], 'eq.1');
    });

    test('skips availability query when no teachers match subject', () async {
      teacherRows = <Map<String, dynamic>>[];

      final results = await remoteRepository.fetchTeachers(
        subject: 'Seni',
        availableAt: DateTime(2026, 12, 21, 9, 0),
      );

      expect(results, isEmpty);
      expect(
        requests.any((uri) => uri.path.endsWith('/teacher_availabilities')),
        isFalse,
      );
    });
  });
}
