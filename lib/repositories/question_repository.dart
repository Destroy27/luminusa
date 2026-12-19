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
          'Skema soal belum diperbarui. Jalankan 008_questions_schema_compatibility.sql di Supabase.',
          code: 'question_schema_missing',
        );
      }
      return AppFailure(
        'Soal gagal dimuat. Periksa koneksi Supabase lalu coba lagi.',
        code: error.code,
      );
    }

    debugPrint('QuestionRepository: operasi gagal (${error.runtimeType})');
    return const AppFailure(
      'Soal gagal dimuat. Periksa koneksi Supabase lalu coba lagi.',
      code: 'unexpected',
    );
  }
}
