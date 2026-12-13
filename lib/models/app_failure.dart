/// Kesalahan aplikasi yang pesannya aman ditampilkan ke pengguna.
///
/// Repository mengubah error teknis (Supabase, jaringan, database) menjadi
/// [AppFailure] agar layar cukup menampilkan [message] tanpa membocorkan detail
/// internal seperti token atau nama tabel.
class AppFailure implements Exception {
  const AppFailure(this.message, {this.code});

  /// Pesan ramah dalam bahasa Indonesia.
  final String message;

  /// Kode teknis singkat untuk log dan debugging, bukan untuk pengguna.
  final String? code;

  @override
  String toString() => 'AppFailure(${code ?? '-'}): $message';
}
