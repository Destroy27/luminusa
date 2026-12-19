/// Status akun pengguna, disimpan di kolom `account_status` tabel `profiles`.
///
/// Nilai `suspended` dan `blacklisted` baru bisa disimpan setelah server
/// menyediakan kolom dan fungsinya (kontrak backend dari Bima). Selama itu,
/// semua akun dibaca sebagai [AccountStatus.active].
enum AccountStatus {
  active('active', 'Aktif'),
  suspended('suspended', 'Ditangguhkan'),
  blacklisted('blacklisted', 'Daftar hitam');

  const AccountStatus(this.dbValue, this.label);

  /// Nilai yang disimpan di database.
  final String dbValue;

  /// Label yang tampil di layar.
  final String label;

  /// Membaca nilai dari database. Nilai yang tidak dikenal dianggap
  /// [AccountStatus.active] supaya aplikasi tidak crash karena data lama.
  static AccountStatus fromDbValue(Object? value) {
    final normalized = value?.toString().trim().toLowerCase();
    for (final status in AccountStatus.values) {
      if (status.dbValue == normalized) return status;
    }
    return AccountStatus.active;
  }
}
