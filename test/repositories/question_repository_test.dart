import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:luminusa/models/app_failure.dart';
import 'package:luminusa/models/question.dart';
import 'package:luminusa/repositories/question_repository.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() {
  group('QuestionRepository.fetchPublished', () {
    late HttpServer server;
    late SupabaseClient client;
    late QuestionRepository repository;
    late String requestMethod;
    late Uri requestUri;
    var responseStatus = HttpStatus.ok;
    Object? responseBody;

    setUp(() async {
      requestMethod = '';
      requestUri = Uri();
      server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      server.listen((request) async {
        requestMethod = request.method;
        requestUri = request.uri;
        request.response
          ..statusCode = responseStatus
          ..headers.contentType = ContentType.json
          ..write(
            jsonEncode(
              responseBody ??
                  [
                    _questionRow(
                      id: '8d332b79-a1a6-42de-9f7c-e52229d1cda8',
                      subject: 'Bahasa Indonesia',
                      prompt: 'Apa lawan kata rajin?',
                    ),
                    _questionRow(
                      id: 'd2a3ae96-2e50-4a2d-b04a-71a101a4d39b',
                      subject: 'Matematika',
                      prompt: 'Berapakah hasil 2 + 2?',
                    ),
                  ],
            ),
          );
        await request.response.close();
      });

      client = SupabaseClient(
        'http://127.0.0.1:${server.port}',
        'test-anon-key',
      );
      repository = QuestionRepository(client: client);
    });

    tearDown(() async {
      await client.dispose();
      await server.close(force: true);
    });

    test(
      'hanya membaca soal terbit dan mengurutkannya berdasarkan mapel',
      () async {
        final questions = await repository.fetchPublished();

        expect(requestMethod, 'GET');
        expect(requestUri.path, '/rest/v1/questions');
        expect(requestUri.queryParameters['is_published'], 'eq.true');
        expect(
          requestUri.queryParameters['order'],
          'subject.asc.nullslast,id.asc.nullslast',
        );
        expect(questions, hasLength(2));
        expect(questions.first, isA<Question>());
        expect(questions.map((question) => question.subject), [
          'Bahasa Indonesia',
          'Matematika',
        ]);
      },
    );

    test('menjelaskan migration saat kolom soal belum tersedia', () async {
      responseStatus = HttpStatus.badRequest;
      responseBody = {
        'code': '42703',
        'details': null,
        'hint': null,
        'message': 'column grade_level does not exist',
      };

      await expectLater(
        repository.fetchPublished(),
        throwsA(
          isA<AppFailure>()
              .having(
                (failure) => failure.code,
                'code',
                'question_schema_missing',
              )
              .having(
                (failure) => failure.message,
                'message',
                contains('008_questions_schema_compatibility.sql'),
              ),
        ),
      );
    });
  });
}

Map<String, dynamic> _questionRow({
  required String id,
  required String subject,
  required String prompt,
}) {
  return {
    'id': id,
    'subject': subject,
    'grade_level': 4,
    'prompt': prompt,
    'options': ['Pilihan A', 'Pilihan B', 'Pilihan C', 'Pilihan D'],
    'correct_option_index': 0,
    'explanation': 'Penjelasan jawaban.',
  };
}
