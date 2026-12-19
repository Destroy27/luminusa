/// Status akun pengguna, disimpan di kolom `account_status` tabel `profiles`.
///
/// Nilai database mengikuti `supabase/010_admin_users_management.sql`
/// (`aktif`, `suspend`, `blacklist`).
enum AccountStatus {
  active('aktif', 'Aktif'),
  suspended('suspend', 'Suspend'),
  blacklisted('blacklist', 'Blacklist');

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
