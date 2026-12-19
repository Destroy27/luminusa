import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/app_failure.dart';
import 'app_config.dart';

/// Satu pintu masuk ke Supabase.
///
/// Layar dan provider tidak memanggil `Supabase.instance` langsung; semuanya
/// lewat service ini supaya mudah diganti saat pengujian dan mudah ditelusuri.
/// Pengembangan lanjutan (navigasi, sesi) ada di tanggung jawab T04.
class SupabaseService {
  SupabaseService._();

  static final SupabaseService instance = SupabaseService._();

  SupabaseClient? _client;
  String? _initError;

  /// `true` bila klien Supabase siap dipakai.
  bool get isConfigured => _client != null;

  /// Pesan bantuan bila inisialisasi tidak berhasil.
  String? get initError => _initError;

  /// Klien Supabase aktif.
  ///
  /// Melempar [AppFailure] dengan pesan ramah bila kunci belum diisi, sehingga
  /// layar tidak crash dan cukup menampilkan pesan.
  SupabaseClient get client {
    final client = _client;
    if (client == null) {
      throw AppFailure(
        _initError ?? 'Supabase belum tersambung. Periksa konfigurasi .env lalu coba lagi.',
        code: 'supabase_not_configured',
      );
    }
    return client;
  }

  /// Menyiapkan klien Supabase dari [AppConfig].
  ///
  /// Mengembalikan `false` (tanpa melempar error) bila kunci belum diisi atau
  /// koneksi awal gagal, supaya aplikasi tetap bisa dibuka untuk pengujian UI.
  Future<bool> initialize(AppConfig config) async {
    if (_client != null) return true;
    if (!config.hasSupabaseCredentials) {
      _initError = config.setupHint;
      return false;
    }

    try {
      await Supabase.initialize(
        url: config.supabaseUrl,
        // Supabase menyebut kunci publik ini "publishable key"; nilai yang sama
        // dengan anon key lama yang tertulis di .env.example.
        publishableKey: config.supabaseAnonKey,
        debug: kDebugMode,
      );
      _client = Supabase.instance.client;
      _initError = null;
      return true;
    } catch (error) {
      debugPrint('SupabaseService: gagal inisialisasi ($error)');
      _initError =
          'Supabase gagal tersambung. Periksa SUPABASE_URL dan '
          'SUPABASE_ANON_KEY di file config.env, lalu jalankan ulang aplikasi.';
      return false;
    }
  }

  /// Melepas klien, dipakai saat pengujian.
  @visibleForTesting
  void reset() {
    _client = null;
    _initError = null;
  }
}
