import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/app_failure.dart';
import '../models/question.dart';
import '../services/supabase_service.dart';

class QuestionRepository {
  QuestionRepository({SupabaseClient? client}) : _clientOverride = client;

  static const String questionsTable = 'questions';

  final SupabaseClient? _clientOverride;

  SupabaseClient get _client =>
      _clientOverride ?? SupabaseService.instance.client;

  Future<List<Question>> fetchPublished() async {
    try {
      final rows = await _client
          .from(questionsTable)
          .select()
          .eq('is_published', true)
          .order('subject', ascending: true)
          .order('id', ascending: true);
      return rows
          .map((row) => Question.fromMap(Map<String, dynamic>.from(row)))
          .toList(growable: false);
    } catch (error) {
      throw _failureFrom(error);
    }
  }

  Future<List<Question>> fetchForTeacher(String teacherId) async {
    try {
      final rows = await _client
          .from(questionsTable)
          .select()
          .eq('teacher_id', teacherId)
          .order('created_at', ascending: false);
      return rows
          .map((row) => Question.fromMap(Map<String, dynamic>.from(row)))
          .toList(growable: false);
    } catch (error) {
      throw _failureFrom(error);
    }
  }

  Future<Question> createForTeacher({
    required String teacherId,
    required String subject,
    required int gradeLevel,
    required String prompt,
    required List<String> options,
    required int correctOptionIndex,
    String? explanation,
  }) async {
    try {
      final row = await _client
          .from(questionsTable)
          .insert({
            'teacher_id': teacherId,
            'subject': subject.trim(),
            'grade_level': gradeLevel,
            'prompt': prompt.trim(),
            'options': options.map((option) => option.trim()).toList(),
            'correct_option_index': correctOptionIndex,
            'explanation': _emptyToNull(explanation),
            'is_published': false,
          })
          .select()
          .single();
      return Question.fromMap(Map<String, dynamic>.from(row));
    } catch (error) {
      throw _failureFrom(error);
    }
  }

  Future<Question> updateForTeacher({
    required String questionId,
    required String teacherId,
    required String subject,
    required int gradeLevel,
    required String prompt,
    required List<String> options,
    required int correctOptionIndex,
    String? explanation,
  }) async {
    try {
      final row = await _client
          .from(questionsTable)
          .update({
            'subject': subject.trim(),
            'grade_level': gradeLevel,
            'prompt': prompt.trim(),
            'options': options.map((option) => option.trim()).toList(),
            'correct_option_index': correctOptionIndex,
            'explanation': _emptyToNull(explanation),
          })
          .eq('id', questionId)
          .eq('teacher_id', teacherId)
          .select()
          .maybeSingle();
      if (row == null) {
        throw const AppFailure(
          'Soal tidak ditemukan atau sudah digunakan dalam latihan.',
          code: 'question_locked',
        );
      }
      return Question.fromMap(Map<String, dynamic>.from(row));
    } catch (error) {
      throw _failureFrom(error);
    }
  }

  Future<void> deleteForTeacher({
    required String questionId,
    required String teacherId,
  }) async {
    try {
      final row = await _client
          .from(questionsTable)
          .delete()
          .eq('id', questionId)
          .eq('teacher_id', teacherId)
          .select('id')
          .maybeSingle();
      if (row == null) {
        throw const AppFailure(
          'Soal tidak ditemukan atau sudah digunakan dalam latihan.',
          code: 'question_locked',
        );
      }
    } catch (error) {
      throw _failureFrom(error);
    }
  }

  AppFailure _failureFrom(Object error) {
    if (error is AppFailure) return error;
    if (error is PostgrestException) {
      debugPrint(
        'QuestionRepository: operasi gagal (${error.code ?? 'unknown'})',
      );
      if (error.code == '42501') {
        return const AppFailure(
          'Akses soal ditolak. Pastikan Anda masuk dengan akun yang berwenang.',
          code: 'forbidden',
        );
      }
      if (error.code == '42P01') {
        return const AppFailure(
          'Tabel soal belum tersedia. Pastikan skrip SQL inti sudah dijalankan di Supabase.',
          code: 'question_schema_missing',
        );
      }
      if (error.code == '42703' || error.code == 'PGRST204') {
        return const AppFailure(
          'Skema soal belum diperbarui. Jalankan 008_questions_schema_compatibility.sql dan 011_teacher_practice_assignments.sql di Supabase.',
          code: 'question_schema_missing',
        );
      }
      if (error.code == '23503') {
        return const AppFailure(
          'Soal sudah digunakan dalam latihan dan tidak dapat dihapus.',
          code: 'question_locked',
        );
      }
      return AppFailure(
        'Soal gagal diproses. Periksa koneksi Supabase lalu coba lagi.',
        code: error.code,
      );
    }

    debugPrint('QuestionRepository: operasi gagal (${error.runtimeType})');
    return const AppFailure(
      'Soal gagal diproses. Periksa koneksi Supabase lalu coba lagi.',
      code: 'unexpected',
    );
  }

  String? _emptyToNull(String? value) {
    final trimmed = value?.trim() ?? '';
    return trimmed.isEmpty ? null : trimmed;
  }
}
