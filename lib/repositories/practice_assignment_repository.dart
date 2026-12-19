import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/assigned_practice.dart';
import '../models/app_failure.dart';
import '../models/practice_assignment.dart';
import '../services/supabase_service.dart';

class PracticeAssignmentRepository {
  PracticeAssignmentRepository({SupabaseClient? client})
    : _clientOverride = client;

  final SupabaseClient? _clientOverride;

  SupabaseClient get _client =>
      _clientOverride ?? SupabaseService.instance.client;

  Future<List<PracticeRecipient>> fetchTeacherRecipients() async {
    try {
      final rows = await _client.rpc('teacher_practice_recipients');
      return (rows as List)
          .map(
            (row) => PracticeRecipient.fromMap(
              Map<String, dynamic>.from(row as Map),
            ),
          )
          .toList(growable: false);
    } catch (error) {
      throw _failureFrom(error);
    }
  }

  Future<Set<String>> fetchAssignedQuestionIds() async {
    try {
      final rows = await _client.rpc('teacher_assigned_question_ids');
      return (rows as List)
          .map((row) => (row as Map)['question_id'] as String)
          .toSet();
    } catch (error) {
      throw _failureFrom(error);
    }
  }

  Future<String> createAssignment({
    required String bookingId,
    required String title,
    required List<String> questionIds,
  }) async {
    try {
      final result = await _client.rpc(
        'create_practice_assignment',
        params: {
          'p_booking_id': bookingId,
          'p_title': title.trim(),
          'p_question_ids': questionIds,
        },
      );
      if (result is! String || result.isEmpty) {
        throw const FormatException('ID latihan yang dibuat tidak valid.');
      }
      return result;
    } catch (error) {
      throw _failureFrom(error);
    }
  }

  Future<List<PracticeAssignmentSummary>> fetchTeacherAssignments() async {
    try {
      final rows = await _client.rpc('list_teacher_practice_assignments');
      return (rows as List)
          .map(
            (row) => PracticeAssignmentSummary.fromTeacherMap(
              Map<String, dynamic>.from(row as Map),
            ),
          )
          .toList(growable: false);
    } catch (error) {
      throw _failureFrom(error);
    }
  }

  Future<List<PracticeAssignmentSummary>> fetchParentAssignments() async {
    try {
      final rows = await _client.rpc('list_parent_practice_assignments');
      return (rows as List)
          .map(
            (row) => PracticeAssignmentSummary.fromParentMap(
              Map<String, dynamic>.from(row as Map),
            ),
          )
          .toList(growable: false);
    } catch (error) {
      throw _failureFrom(error);
    }
  }

  Future<AssignedPractice> fetchAssignedPractice(String assignmentId) async {
    try {
      final result = await _client.rpc(
        'get_assigned_practice',
        params: {'p_assignment_id': assignmentId},
      );
      if (result is! Map) {
        throw const FormatException('Data latihan yang diterima tidak valid.');
      }
      return AssignedPractice.fromMap(Map<String, dynamic>.from(result));
    } catch (error) {
      throw _failureFrom(error);
    }
  }

  Future<PracticeAttemptResult> submitAttempt({
    required String assignmentId,
    required List<Map<String, Object>> answers,
  }) async {
    try {
      final result = await _client.rpc(
        'submit_practice_attempt',
        params: {'p_assignment_id': assignmentId, 'p_answers': answers},
      );
      if (result is! Map) {
        throw const FormatException('Hasil latihan yang diterima tidak valid.');
      }
      return PracticeAttemptResult.fromMap(Map<String, dynamic>.from(result));
    } catch (error) {
      throw _failureFrom(error);
    }
  }

  AppFailure _failureFrom(Object error) {
    if (error is AppFailure) return error;
    if (error is PostgrestException) {
      debugPrint(
        'PracticeAssignmentRepository: ${error.message} (${error.code})',
      );
      if (error.code == '42501') {
        return const AppFailure(
          'Anda tidak memiliki izin untuk mengakses latihan ini.',
          code: 'forbidden',
        );
      }
      if (error.code == 'PGRST202' ||
          error.code == '42P01' ||
          error.code == '42703') {
        return const AppFailure(
          'Fitur tugas latihan belum siap. Jalankan 011_teacher_practice_assignments.sql di Supabase.',
          code: 'practice_schema_missing',
        );
      }
      if (error.code == '22023') {
        return AppFailure(error.message, code: 'invalid_practice');
      }
    }
    debugPrint('PracticeAssignmentRepository: error tak terduga ($error)');
    return const AppFailure(
      'Latihan gagal diproses. Periksa koneksi lalu coba lagi.',
      code: 'unexpected',
    );
  }
}
