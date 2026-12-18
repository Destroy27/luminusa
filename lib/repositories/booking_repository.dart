import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/app_failure.dart';
import '../models/booking.dart';
import '../services/supabase_service.dart';

/// Akses data pesanan sesi (T16).
class BookingRepository {
  BookingRepository({SupabaseClient? client}) : _clientOverride = client;

  final SupabaseClient? _clientOverride;
  static const String bookingsTable = 'bookings';

  SupabaseClient get _client =>
      _clientOverride ?? SupabaseService.instance.client;

  /// Membuat pesanan baru dengan status "menunggu".
  Future<Booking> create({
    required String parentId,
    required String teacherId,
    required String subject,
    required DateTime scheduledAt,
    required DateTime endAt,
    String? notes,
  }) async {
    try {
      final row = await _client
          .from(bookingsTable)
          .insert(<String, dynamic>{
            'parent_id': parentId,
            'teacher_id': teacherId,
            'subject': subject,
            'scheduled_at': scheduledAt.toUtc().toIso8601String(),
            'end_at': endAt.toUtc().toIso8601String(),
            'notes': notes,
            'status': BookingStatus.menunggu.value,
          })
          .select()
          .single();
      return Booking.fromMap(row);
    } catch (error) {
      throw _failureFrom(error);
    }
  }

  Future<List<Booking>> fetchForParent(String parentId) =>
      _fetch('parent_id', parentId);

  Future<List<Booking>> fetchForTeacher(String teacherId) =>
      _fetch('teacher_id', teacherId);

  Future<Booking> updateStatus(String bookingId, BookingStatus status) async {
    try {
      final row = await _client
          .from(bookingsTable)
          .update(<String, dynamic>{
            'status': status.value,
            'updated_at': DateTime.now().toUtc().toIso8601String(),
          })
          .eq('id', bookingId)
          .select()
          .maybeSingle();
      if (row == null) {
        throw const AppFailure(
          'Pesanan tidak ditemukan atau tidak boleh diubah.',
          code: 'not_updated',
        );
      }
      return Booking.fromMap(row);
    } catch (error) {
      throw _failureFrom(error);
    }
  }

  Future<List<Booking>> _fetch(String column, String userId) async {
    try {
      final rows = await _client
          .from(bookingsTable)
          .select()
          .eq(column, userId)
          .order('scheduled_at', ascending: true);
      return rows.map(Booking.fromMap).toList();
    } catch (error) {
      throw _failureFrom(error);
    }
  }

  AppFailure _failureFrom(Object error) {
    if (error is AppFailure) return error;
    if (error is PostgrestException) {
      debugPrint('BookingRepository: ${error.message} (${error.code})');
      if (error.code == '42501') {
        return const AppFailure(
          'Akses ditolak. Pastikan Anda sudah masuk.',
          code: 'forbidden',
        );
      }
      return AppFailure('Pesanan gagal diproses. Coba lagi.', code: error.code);
    }
    debugPrint('BookingRepository: error tak terduga ($error)');
    return const AppFailure(
      'Pesanan gagal diproses. Periksa koneksi lalu coba lagi.',
      code: 'unexpected',
    );
  }
}

class BookingRealtimeRepository {
  BookingRealtimeRepository({SupabaseClient? client})
    : _clientOverride = client;

  final SupabaseClient? _clientOverride;

  SupabaseClient get _client =>
      _clientOverride ?? SupabaseService.instance.client;

  Stream<List<Booking>> watchForParent(String parentId) {
    return _client
        .from(BookingRepository.bookingsTable)
        .stream(primaryKey: ['id'])
        .eq('parent_id', parentId)
        .order('scheduled_at')
        .map((rows) => rows.map(Booking.fromMap).toList());
  }
}
