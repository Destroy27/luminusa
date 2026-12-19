import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/app_failure.dart';
import '../models/report.dart';
import '../services/supabase_service.dart';

/// Akses data laporan perkembangan belajar (T21).
class ReportRepository {
  ReportRepository({SupabaseClient? client}) : _clientOverride = client;

  static const String reportsTable = 'reports';

  final SupabaseClient? _clientOverride;

  SupabaseClient get _client =>
      _clientOverride ?? SupabaseService.instance.client;

  /// Menyimpan laporan untuk sesi yang sudah selesai.
  Future<Report> createReport(Report report) async {
    try {
      final row = await _client
          .from(reportsTable)
          .insert(report.toInsertMap())
          .select()
          .single();
      return Report.fromMap(Map<String, dynamic>.from(row));
    } catch (error) {
      throw _failureFrom(error, action: 'Laporan gagal disimpan');
    }
  }

  /// Membaca laporan milik orang tua, dimulai dari laporan terbaru.
  Future<List<Report>> fetchForParent(String parentId) async {
    if (parentId.trim().isEmpty) {
      throw ArgumentError.value(parentId, 'parentId', 'Tidak boleh kosong.');
    }

    try {
      final rows = await _client
          .from(reportsTable)
          .select()
          .eq('parent_id', parentId)
          .order('created_at', ascending: false);
      return rows
          .map((row) => Report.fromMap(Map<String, dynamic>.from(row)))
          .toList(growable: false);
    } catch (error) {
      throw _failureFrom(error, action: 'Laporan gagal dimuat');
    }
  }

  /// Membaca laporan berdasarkan sesi; `null` jika laporan belum dibuat.
  Future<Report?> fetchByBookingId(String bookingId) async {
    if (bookingId.trim().isEmpty) {
      throw ArgumentError.value(bookingId, 'bookingId', 'Tidak boleh kosong.');
    }

    try {
      final row = await _client
          .from(reportsTable)
          .select()
          .eq('booking_id', bookingId)
          .maybeSingle();
      if (row == null) return null;
      return Report.fromMap(Map<String, dynamic>.from(row));
    } catch (error) {
      throw _failureFrom(error, action: 'Laporan gagal dimuat');
    }
  }

  AppFailure _failureFrom(Object error, {required String action}) {
    if (error is AppFailure) return error;
    if (error is PostgrestException) {
      debugPrint(
        'ReportRepository: operasi gagal (${error.code ?? 'unknown'})',
      );
      switch (error.code) {
        case '42501':
          return const AppFailure(
            'Akses laporan ditolak. Pastikan Anda masuk dengan akun yang berwenang.',
            code: 'forbidden',
          );
        case '23505':
          return const AppFailure(
            'Laporan untuk sesi ini sudah tersedia.',
            code: 'report_exists',
          );
        case '23502':
          return const AppFailure(
            'Skema laporan Supabase belum cocok. Jalankan migration laporan terbaru.',
            code: 'report_schema_mismatch',
          );
        case '42P01':
        case '42703':
          return const AppFailure(
            'Skema laporan belum tersedia. Jalankan skrip SQL inti terbaru di Supabase.',
            code: 'report_schema_missing',
          );
        default:
          return AppFailure(
            '$action. Periksa koneksi Supabase lalu coba lagi.',
            code: error.code,
          );
      }
    }

    debugPrint('ReportRepository: operasi gagal (${error.runtimeType})');
    return AppFailure(
      '$action. Periksa koneksi Supabase lalu coba lagi.',
      code: 'unexpected',
    );
  }
}
