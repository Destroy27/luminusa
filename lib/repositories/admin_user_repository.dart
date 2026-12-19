import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/account_status.dart';
import '../models/admin_user_summary.dart';
import '../models/app_failure.dart';
import '../services/supabase_service.dart';

/// Akses data layar Pengguna admin: daftar semua pengguna dan perubahan
/// status akun (suspend, blacklist).
///
/// Keduanya memanggil fungsi server di
/// `supabase/006_admin_users_management.sql`. Fungsi itu baru ada setelah
/// skrip tersebut dijalankan di Supabase; sebelum itu pemanggilan gagal
/// dengan pesan [serverNotReadyMessage].
class AdminUserRepository {
  AdminUserRepository({SupabaseClient? client}) : _clientOverride = client;

  final SupabaseClient? _clientOverride;

  static const String listUsersRpc = 'admin_list_users';
  static const String setUserStatusRpc = 'admin_set_user_status';

  /// Kode PostgREST saat fungsi belum ada di server.
  static const String _functionMissingCode = 'pgrst202';

  /// Pesan saat skrip admin belum dijalankan di server.
  static const String serverNotReadyMessage =
      'Fitur pengguna belum tersedia di server. Skrip admin (006) perlu dijalankan lebih dulu.';

  SupabaseClient get _client =>
      _clientOverride ?? SupabaseService.instance.client;

  /// Daftar semua pengguna beserta performanya, terbaru lebih dulu.
  Future<List<AdminUserSummary>> fetchUsers() async {
    try {
      final rows = await _client.rpc(listUsersRpc) as List;
      return rows
          .map(
            (row) =>
                AdminUserSummary.fromMap(Map<String, dynamic>.from(row as Map)),
          )
          .where((user) => user.id.trim().isNotEmpty)
          .toList();
    } catch (error) {
      throw _failureFrom(error);
    }
  }

  /// Mengubah status akun pengguna lewat fungsi `admin_set_user_status`.
  ///
  /// [reason] boleh kosong; server menyimpannya sebagai alasan perubahan.
  Future<void> setAccountStatus({
    required String userId,
    required AccountStatus status,
    String reason = '',
  }) async {
    final trimmedReason = reason.trim();
    try {
      await _client.rpc(
        setUserStatusRpc,
        params: {
          'target_user_id': userId,
          'new_status': status.dbValue,
          // Parameter kosong tidak dikirim agar server memakai nilai bawaannya.
          if (trimmedReason.isNotEmpty) 'reason': trimmedReason,
        },
      );
    } catch (error) {
      throw _failureFrom(error);
    }
  }

  AppFailure _failureFrom(Object error) {
    if (error is AppFailure) return error;
    if (error is PostgrestException) {
      debugPrint('AdminUserRepository: ${error.message} (${error.code})');
      final code = (error.code ?? '').toLowerCase();
      if (code == _functionMissingCode) {
        return const AppFailure(
          serverNotReadyMessage,
          code: 'admin_rpc_missing',
        );
      }
      // Pesan dari fungsi server sudah berupa teks Indonesia yang aman
      // ditampilkan, misalnya "Hanya admin yang boleh mengubah status akun."
      if (code == 'p0001') {
        return AppFailure(error.message, code: 'admin_rejected');
      }
      if (code == '42501') {
        return const AppFailure(
          'Akses ditolak. Halaman ini hanya untuk admin.',
          code: 'forbidden',
        );
      }
    }
    debugPrint('AdminUserRepository: error tak terduga ($error)');
    return const AppFailure(
      'Permintaan ke server gagal. Periksa koneksi lalu coba lagi.',
      code: 'unexpected',
    );
  }
}
