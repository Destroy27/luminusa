import 'package:flutter/foundation.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';

/// Konfigurasi publik aplikasi dari file `config.env`.
///
/// Hanya berisi alamat proyek Supabase dan anon key. Anon key memang aman
/// dipasang di aplikasi karena akses data dibatasi Row Level Security; jangan
/// pernah menaruh service role key di sini.
class AppConfig {
  const AppConfig({
    required this.supabaseUrl,
    required this.supabaseAnonKey,
    this.envFileLoaded = false,
  });

  static const String supabaseUrlKey = 'SUPABASE_URL';
  static const String supabaseAnonKeyKey = 'SUPABASE_ANON_KEY';

  /// Nilai contoh di `.env.example` selalu diawali `isi_`.
  static const String placeholderPrefix = 'isi_';

  final String supabaseUrl;
  final String supabaseAnonKey;

  /// `true` bila file `config.env` berhasil dibaca dari aset aplikasi.
  final bool envFileLoaded;

  /// `true` bila URL dan anon key terisi serta bentuknya masuk akal.
  bool get hasSupabaseCredentials {
    if (supabaseAnonKey.isEmpty) return false;
    if (isPlaceholder(supabaseAnonKey)) return false;
    final uri = Uri.tryParse(supabaseUrl);
    if (uri == null) return false;
    if (uri.scheme != 'https' && uri.scheme != 'http') return false;
    return uri.host.isNotEmpty;
  }

  /// Pesan bantuan yang tampil di layar bila kunci belum diisi.
  String get setupHint {
    if (!envFileLoaded) {
      return 'File config.env belum terbaca. Salin .env.example menjadi config.env, '
          'lalu jalankan ulang aplikasi.';
    }
    return 'Kunci Supabase belum diisi. Buka file config.env lalu isi $supabaseUrlKey '
        'dan $supabaseAnonKeyKey milik proyek Supabase, kemudian jalankan '
        'ulang aplikasi.';
  }

  static bool isPlaceholder(String value) {
    return value.trim().toLowerCase().startsWith(placeholderPrefix);
  }

  /// Membaca `config.env` dari aset aplikasi, dengan cadangan `--dart-define`.
  ///
  /// Tidak pernah melempar error: bila file belum ada (misalnya di mesin baru),
  /// aplikasi tetap terbuka dan menampilkan petunjuk pengisian kunci.
  static Future<AppConfig> load() async {
    var loaded = false;
    try {
      await dotenv.load(fileName: 'config.env');
      loaded = true;
    } catch (error) {
      debugPrint('AppConfig: file config.env belum tersedia ($error)');
    }

    // Cadangan untuk build CI tanpa file .env: --dart-define=SUPABASE_URL=...
    const urlFromDefine = String.fromEnvironment(supabaseUrlKey);
    const anonKeyFromDefine = String.fromEnvironment(supabaseAnonKeyKey);

    String read(String key) {
      final fromFile = loaded ? (dotenv.maybeGet(key) ?? '').trim() : '';
      if (fromFile.isNotEmpty) return fromFile;
      return (key == supabaseUrlKey ? urlFromDefine : anonKeyFromDefine).trim();
    }

    return AppConfig(
      supabaseUrl: read(supabaseUrlKey),
      supabaseAnonKey: read(supabaseAnonKeyKey),
      envFileLoaded: loaded,
    );
  }
}
