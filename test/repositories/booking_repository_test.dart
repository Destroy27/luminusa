import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:luminusa/models/booking.dart';
import 'package:luminusa/repositories/booking_repository.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() {
  group('BookingRepository.updateStatus', () {
    late HttpServer server;
    late SupabaseClient client;
    late BookingRepository repository;
    late String requestMethod;
    late Map<String, dynamic> requestPayload;

    setUp(() async {
      requestMethod = '';
      requestPayload = {};
      server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      server.listen((request) async {
        requestMethod = request.method;
        final body = await utf8.decoder.bind(request).join();
        requestPayload = jsonDecode(body) as Map<String, dynamic>;
        request.response
          ..statusCode = HttpStatus.ok
          ..headers.contentType = ContentType.json
          ..write(
            jsonEncode({
              'id': 'booking-1',
              'parent_id': 'parent-1',
              'teacher_id': 'teacher-1',
              'subject': 'Matematika',
              'scheduled_at': '2026-12-20T10:00:00.000Z',
              'end_at': '2026-12-20T11:00:00.000Z',
              'status': 'diterima',
              'notes': null,
            }),
          );
        await request.response.close();
      });

      client = SupabaseClient(
        'http://127.0.0.1:${server.port}',
        'test-anon-key',
      );
      repository = BookingRepository(client: client);
    });

    tearDown(() async {
      await client.dispose();
      await server.close(force: true);
    });

    test(
      'mengirim hanya status agar updated_at diisi trigger database',
      () async {
        final updated = await repository.updateStatus(
          'booking-1',
          BookingStatus.diterima,
        );

        expect(requestMethod, 'PATCH');
        expect(requestPayload, {'status': 'diterima'});
        expect(updated.status, BookingStatus.diterima);
      },
    );
  });
}
