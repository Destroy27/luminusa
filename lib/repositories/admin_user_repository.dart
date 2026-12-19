import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/account_status.dart';
import '../models/admin_user_summary.dart';
import '../models/app_failure.dart';
import '../services/supabase_service.dart';

/// Akses data layar Pengguna admin: daftar semua pengguna dan perubahan
/// status akun (suspend, daftar hitam).
///
/// Bagian yang sudah terhubung ke server: membaca tabel `profiles`.
/// Bagian yang menunggu kontrak backend dari Bima: kolom status akun, angka
/// performa, dan fungsi untuk menyimpan status. Lihat [canModerate].
class AdminUserRepository {
  AdminUserRepository({SupabaseClient? client}) : _clientOverride = client;

  final SupabaseClient? _clientOverride;
  static const String profilesTable = 'profiles';

  SupabaseClient get _client =>
      _clientOverride ?? SupabaseService.instance.client;

  /// `true` bila server sudah bisa menyimpan status akun (suspend dan daftar
  /// hitam). Selama kolom dan fungsinya belum ada di server, nilainya `false`
  /// dan [setAccountStatus] tidak mengirim apa pun.
  bool get canModerate => false;

  /// Daftar semua pengguna, terbaru lebih dulu.
  Future<List<AdminUserSummary>> fetchUsers() async {
    try {
      final rows = await _client
          .from(profilesTable)
          .select()
          .order('created_at', ascending: false);
      return (rows as List)
          .map(
            (row) => AdminUserSummary.fromMap(
              Map<String, dynamic>.from(row as Map),
            ),
          )
          .where((user) => user.id.trim().isNotEmpty)
          .toList();
    } catch (error) {
      throw _failureFrom(error);
    }
  }

  /// Menyimpan status akun pengguna.
  ///
  /// Belum terhubung: menunggu kolom `account_status` dan fungsi admin di
  /// server. Sampai itu ada, pemanggilan selalu gagal dengan pesan yang aman
  /// ditampilkan dan tidak mengubah data apa pun.
  Future<void> setAccountStatus({
    required String userId,
    required AccountStatus status,
  }) async {
    throw const AppFailure(
      'Perubahan status akun belum tersedia. Pembaruan server masih disiapkan.',
      code: 'moderation_unavailable',
    );
  }

  AppFailure _failureFrom(Object error) {
    if (error is AppFailure) return error;
    debugPrint('AdminUserRepository: error tak terduga ($error)');
    return const AppFailure(
      'Daftar pengguna gagal dimuat. Periksa koneksi lalu coba lagi.',
      code: 'unexpected',
    );
  }
}
