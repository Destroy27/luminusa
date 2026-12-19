import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:luminusa/models/account_status.dart';
import 'package:luminusa/models/app_failure.dart';
import 'package:luminusa/repositories/admin_user_repository.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() {
  group('AdminUserRepository', () {
    late HttpServer server;
    late SupabaseClient client;
    late AdminUserRepository repository;
    late String requestMethod;
    late Uri requestUri;
    late Map<String, dynamic> requestBody;
    var responseStatus = HttpStatus.ok;
    Object? responseBody;

    setUp(() async {
      requestMethod = '';
      requestUri = Uri();
      requestBody = {};
      responseStatus = HttpStatus.ok;
      responseBody = null;
      server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      server.listen((request) async {
        requestMethod = request.method;
        requestUri = request.uri;
        final body = await utf8.decoder.bind(request).join();
        final decodedBody = body.isEmpty ? null : jsonDecode(body);
        requestBody = decodedBody is Map
            ? Map<String, dynamic>.from(decodedBody)
            : <String, dynamic>{};
        final payload =
            responseBody ??
            (requestUri.path == '/rest/v1/rpc/admin_list_users'
                ? [
                    {
                      'id': 'user-1',
                      'email': 'parent@example.com',
                      'full_name': 'Orang Tua',
                      'role': 'orang_tua',
                      'phone': '08123456789',
                      'photo_url': null,
                      'is_verified': false,
                      'account_status': 'aktif',
                      'status_reason': null,
                      'status_changed_at': null,
                      'joined_at': '2026-12-01T10:00:00Z',
                      'total_bookings_as_parent': 2,
                      'total_bookings_as_teacher': 0,
                      'completed_bookings_as_teacher': 0,
                      'avg_rating_as_teacher': null,
                      'review_count_as_teacher': 0,
                      'review_count_given_as_parent': 1,
                    },
                  ]
                : null);
        request.response
          ..statusCode = responseStatus
          ..headers.contentType = ContentType.json
          ..write(jsonEncode(payload));
        await request.response.close();
      });

      client = SupabaseClient(
        'http://127.0.0.1:${server.port}',
        'test-anon-key',
      );
      repository = AdminUserRepository(client: client);
    });

    tearDown(() async {
      await client.dispose();
      await server.close(force: true);
    });

    test('memuat daftar dan ringkasan pengguna melalui RPC admin', () async {
      final users = await repository.fetchUsers();

      expect(requestMethod, 'POST');
      expect(requestUri.path, '/rest/v1/rpc/admin_list_users');
      expect(users, hasLength(1));
      expect(users.single.id, 'user-1');
      expect(users.single.email, 'parent@example.com');
      expect(users.single.accountStatus, AccountStatus.active);
      expect(users.single.totalBookingsAsParent, 2);
      expect(users.single.reviewCountGivenAsParent, 1);
    });

    test('mengirim parameter perubahan status ke RPC admin', () async {
      await repository.setAccountStatus(
        userId: 'user-1',
        status: AccountStatus.suspended,
        reason: 'Permintaan verifikasi',
      );

      expect(requestMethod, 'POST');
      expect(requestUri.path, '/rest/v1/rpc/admin_set_user_status');
      expect(requestBody, {
        'target_user_id': 'user-1',
        'new_status': 'suspend',
        'reason': 'Permintaan verifikasi',
      });
    });

    test('menjelaskan jika fungsi database admin belum diterapkan', () async {
      responseStatus = HttpStatus.notFound;
      responseBody = {
        'code': 'PGRST202',
        'details': null,
        'hint': null,
        'message': 'Function admin_list_users was not found.',
      };

      await expectLater(
        repository.fetchUsers(),
        throwsA(
          isA<AppFailure>()
              .having((failure) => failure.code, 'code', 'admin_rpc_missing')
              .having((failure) => failure.message, 'message', contains('010')),
        ),
      );
    });
  });
}
