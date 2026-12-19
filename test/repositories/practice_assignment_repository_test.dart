import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:luminusa/repositories/practice_assignment_repository.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() {
  group('PracticeAssignmentRepository', () {
    late HttpServer server;
    late SupabaseClient client;
    late PracticeAssignmentRepository repository;
    late String requestPath;
    late String requestBody;
    Object? responseBody;

    setUp(() async {
      requestPath = '';
      requestBody = '';
      responseBody = null;
      server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      server.listen((request) async {
        requestPath = request.uri.path;
        requestBody = await utf8.decoder.bind(request).join();
        request.response
          ..statusCode = HttpStatus.ok
          ..headers.contentType = ContentType.json
          ..write(jsonEncode(responseBody));
        await request.response.close();
      });
      client = SupabaseClient(
        'http://127.0.0.1:${server.port}',
        'test-anon-key',
      );
      repository = PracticeAssignmentRepository(client: client);
    });

    tearDown(() async {
      await client.dispose();
      await server.close(force: true);
    });

    test(
      'mengirim jawaban untuk dinilai di server dan membaca hasilnya',
      () async {
        responseBody = {
          'id': 'attempt-1',
          'score': 1,
          'total_questions': 2,
          'submitted_at': '2026-12-19T10:00:00Z',
        };

        final result = await repository.submitAttempt(
          assignmentId: 'assignment-1',
          answers: const [
            {'question_id': 'question-1', 'selected_option_index': 1},
            {'question_id': 'question-2', 'selected_option_index': 0},
          ],
        );

        expect(requestPath, '/rest/v1/rpc/submit_practice_attempt');
        expect(jsonDecode(requestBody), {
          'p_assignment_id': 'assignment-1',
          'p_answers': [
            {'question_id': 'question-1', 'selected_option_index': 1},
            {'question_id': 'question-2', 'selected_option_index': 0},
          ],
        });
        expect(result.score, 1);
        expect(result.percentage, 50);
      },
    );

    test('membaca soal tugas tanpa menerima kunci jawaban', () async {
      responseBody = {
        'id': 'assignment-1',
        'title': 'Latihan pecahan',
        'subject': 'Matematika',
        'grade_level': 4,
        'questions': [
          {
            'id': 'question-1',
            'prompt': '2 + 2?',
            'options': ['3', '4'],
          },
        ],
      };

      final practice = await repository.fetchAssignedPractice('assignment-1');

      expect(requestPath, '/rest/v1/rpc/get_assigned_practice');
      expect(practice.questions.single.options, ['3', '4']);
      expect(practice.questions.single.prompt, '2 + 2?');
    });
  });
}
