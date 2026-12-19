import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/app_failure.dart';
import '../models/teacher_review.dart';
import '../services/supabase_service.dart';

class TeacherDetailRepository {
  TeacherDetailRepository({SupabaseClient? client}) : _clientOverride = client;

  final SupabaseClient? _clientOverride;
  static const String ratingView = 'teacher_rating_summaries';
  static const String reviewsView = 'teacher_reviews';

  SupabaseClient get _client =>
      _clientOverride ?? SupabaseService.instance.client;

  Future<TeacherRatingSummary> fetchRatingSummary(String teacherId) async {
    try {
      final row = await _client
          .from(ratingView)
          .select('average_rating, review_count')
          .eq('teacher_id', teacherId)
          .maybeSingle();
      if (row == null) return const TeacherRatingSummary();
      return TeacherRatingSummary.fromMap(Map<String, dynamic>.from(row));
    } catch (error) {
      throw _failureFrom(error);
    }
  }

  Future<List<TeacherReview>> fetchReviews(String teacherId) async {
    try {
      final rows = await _client
          .from(reviewsView)
          .select('rating, comment, created_at')
          .eq('teacher_id', teacherId)
          .order('created_at', ascending: false)
          .limit(20);
      return (rows as List)
          .map(
            (row) =>
                TeacherReview.fromMap(Map<String, dynamic>.from(row as Map)),
          )
          .toList(growable: false);
    } catch (error) {
      throw _failureFrom(error);
    }
  }

  AppFailure _failureFrom(Object error) {
    if (error is AppFailure) return error;
    if (error is PostgrestException) {
      debugPrint('TeacherDetailRepository: ${error.message} (${error.code})');
      if (error.code == '42501') {
        return const AppFailure(
          'Akses rating dan ulasan ditolak. Pastikan Anda sudah masuk.',
          code: 'forbidden',
        );
      }
      if (error.code == '42p01' ||
          error.code == '42703' ||
          error.code == 'PGRST205') {
        return const AppFailure(
          'Data ulasan belum tersedia. Pastikan 005_teacher_reviews.sql sudah dijalankan.',
          code: 'schema_not_ready',
        );
      }
    }
    debugPrint('TeacherDetailRepository: error tak terduga ($error)');
    return const AppFailure(
      'Rating dan ulasan gagal dimuat. Periksa koneksi lalu coba lagi.',
      code: 'unexpected',
    );
  }
}
