import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:luminusa/models/app_failure.dart';
import 'package:luminusa/models/report.dart';
import 'package:luminusa/repositories/report_repository.dart';
import 'package:luminusa/services/supabase_service.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() {
  setUp(SupabaseService.instance.reset);

  group('ReportRepository', () {
    test('menolak booking ID kosong sebelum mengakses Supabase', () {
      expect(
        () => ReportRepository().fetchByBookingId(' '),
        throwsArgumentError,
      );
    });

    test('menyampaikan kegagalan konfigurasi saat membaca laporan', () async {
      await expectLater(
        ReportRepository().fetchByBookingId('booking-1'),
        throwsA(
          isA<AppFailure>().having(
            (failure) => failure.code,
            'code',
            'supabase_not_configured',
          ),
        ),
      );
    });

    test('menyampaikan kegagalan konfigurasi saat menyimpan laporan', () async {
      final report = Report(
        bookingId: 'booking-1',
        parentId: 'parent-1',
        teacherId: 'teacher-1',
        material: 'Belajar pecahan',
        understandingLevel: 3,
      );

      await expectLater(
        ReportRepository().createReport(report),
        throwsA(
          isA<AppFailure>().having(
            (failure) => failure.code,
            'code',
            'supabase_not_configured',
          ),
        ),
      );
    });
  });

  group('fetchForParent', () {
    late HttpServer server;
    late SupabaseClient client;
    late ReportRepository repository;
    late String requestMethod;
    late Uri requestUri;

    setUp(() async {
      requestMethod = '';
      requestUri = Uri();
      server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      server.listen((request) async {
        requestMethod = request.method;
        requestUri = request.uri;
        request.response
          ..statusCode = HttpStatus.ok
          ..headers.contentType = ContentType.json
          ..write(
            jsonEncode([
              _reportRow(
                id: 'report-new',
                createdAt: '2026-12-19T10:00:00.000Z',
              ),
              _reportRow(
                id: 'report-old',
                createdAt: '2026-12-18T10:00:00.000Z',
              ),
            ]),
          );
        await request.response.close();
      });

      client = SupabaseClient(
        'http://127.0.0.1:${server.port}',
        'test-anon-key',
      );
      repository = ReportRepository(client: client);
    });

    tearDown(() async {
      await client.dispose();
      await server.close(force: true);
    });

    test(
      'memfilter berdasarkan orang tua dan mengurutkan tanggal terbaru',
      () async {
        final reports = await repository.fetchForParent('parent-1');

        expect(requestMethod, 'GET');
        expect(requestUri.path, '/rest/v1/reports');
        expect(requestUri.queryParameters['parent_id'], 'eq.parent-1');
        expect(
          requestUri.queryParameters['order'],
          'created_at.desc.nullslast',
        );
        expect(reports.map((report) => report.id), [
          'report-new',
          'report-old',
        ]);
      },
    );

    test('menolak parent ID kosong sebelum mengakses Supabase', () {
      expect(() => repository.fetchForParent(' '), throwsArgumentError);
    });
  });

  test(
    'menjelaskan error 23502 sebagai ketidakcocokan skema laporan',
    () async {
      final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      server.listen((request) async {
        await request.drain();
        request.response
          ..statusCode = HttpStatus.badRequest
          ..headers.contentType = ContentType.json
          ..write(
            jsonEncode({
              'code': '23502',
              'details': null,
              'hint': null,
              'message': 'null value in column "summary" of relation "reports" violates not-null constraint',
            }),
          );
        await request.response.close();
      });

      final client = SupabaseClient(
        'http://127.0.0.1:${server.port}',
        'test-anon-key',
      );
      addTearDown(() async {
        await client.dispose();
        await server.close(force: true);
      });

      final repository = ReportRepository(client: client);
      final report = Report(
        bookingId: 'booking-1',
        parentId: 'parent-1',
        teacherId: 'teacher-1',
        material: 'Belajar pecahan',
        understandingLevel: 3,
      );

      await expectLater(
        repository.createReport(report),
        throwsA(
          isA<AppFailure>().having(
            (failure) => failure.code,
            'code',
            'report_schema_mismatch',
          ),
        ),
      );
    },
  );
}

Map<String, dynamic> _reportRow({
  required String id,
  required String createdAt,
}) {
  return {
    'id': id,
    'booking_id': 'booking-$id',
    'parent_id': 'parent-1',
    'teacher_id': 'teacher-1',
    'material': 'Materi $id',
    'understanding_level': 4,
    'notes': 'Catatan $id',
    'created_at': createdAt,
    'updated_at': createdAt,
  };
}
