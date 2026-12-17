import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/app_failure.dart';
import '../models/teacher_review.dart';
import '../services/supabase_service.dart';

class ReviewRepository {
  ReviewRepository({SupabaseClient? client}) : _clientOverride = client;

  final SupabaseClient? _clientOverride;

  SupabaseClient get _client =>
      _clientOverride ?? SupabaseService.instance.client;

  Future<List<ReviewableBooking>> fetchReviewableBookings(
    String teacherId,
  ) async {
    final userId = _client.auth.currentUser?.id;
    if (userId == null) {
      throw const AppFailure(
        'Silakan masuk sebagai orang tua untuk memberi ulasan.',
        code: 'unauthenticated',
      );
    }

    try {
      final bookings = await _client
          .from('bookings')
          .select('id, subject, scheduled_at')
          .eq('parent_id', userId)
          .eq('teacher_id', teacherId)
          .eq('status', 'selesai')
          .order('scheduled_at', ascending: false);
      final reviews = await _client
          .from('reviews')
          .select('booking_id')
          .eq('parent_id', userId)
          .eq('teacher_id', teacherId);
      final reviewedBookingIds = (reviews as List)
          .map((row) => (row as Map)['booking_id'].toString())
          .toSet();

      return (bookings as List)
          .map(
            (row) => ReviewableBooking.fromMap(
              Map<String, dynamic>.from(row as Map),
            ),
          )
          .where((booking) => !reviewedBookingIds.contains(booking.id))
          .toList(growable: false);
    } catch (error) {
      throw _failureFrom(error);
    }
  }

  Future<void> submitReview({
    required String teacherId,
    required String bookingId,
    required int rating,
    String? comment,
  }) async {
    if (rating < 1 || rating > 5) {
      throw const AppFailure(
        'Pilih rating antara 1 sampai 5 bintang.',
        code: 'invalid_rating',
      );
    }

    final userId = _client.auth.currentUser?.id;
    if (userId == null) {
      throw const AppFailure(
        'Silakan masuk sebagai orang tua untuk memberi ulasan.',
        code: 'unauthenticated',
      );
    }

    try {
      final normalizedComment = comment?.trim();
      await _client.from('reviews').insert(<String, dynamic>{
        'booking_id': bookingId,
        'parent_id': userId,
        'teacher_id': teacherId,
        'rating': rating,
        if (normalizedComment != null && normalizedComment.isNotEmpty)
          'comment': normalizedComment,
      });
    } catch (error) {
      throw _failureFrom(error);
    }
  }

  AppFailure _failureFrom(Object error) {
    if (error is AppFailure) return error;
    if (error is PostgrestException) {
      debugPrint('ReviewRepository: ${error.message} (${error.code})');
      if (error.code == '42501') {
        return const AppFailure(
          'Ulasan hanya dapat dikirim setelah sesi selesai.',
          code: 'forbidden',
        );
      }
      if (error.code == '23505') {
        return const AppFailure(
          'Sesi ini sudah memiliki ulasan.',
          code: 'already_reviewed',
        );
      }
      if (error.code == '42p01' ||
          error.code == '42703' ||
          error.code == 'PGRST205') {
        return const AppFailure(
          'Fitur ulasan belum tersedia. Pastikan migrasi T02 sudah dijalankan.',
          code: 'schema_not_ready',
        );
      }
    }
    debugPrint('ReviewRepository: error tak terduga ($error)');
    return const AppFailure(
      'Ulasan gagal diproses. Periksa koneksi lalu coba lagi.',
      code: 'unexpected',
    );
  }
}
