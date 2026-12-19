import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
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
              _questionRow(
                id: 1,
                subject: 'Bahasa Indonesia',
                prompt: 'Apa lawan kata rajin?',
              ),
              _questionRow(
                id: 2,
                subject: 'Matematika',
                prompt: 'Berapakah hasil 2 + 2?',
              ),
            ]),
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
  });
}

Map<String, dynamic> _questionRow({
  required int id,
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
