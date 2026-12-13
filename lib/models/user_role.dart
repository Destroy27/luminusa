/// Peran pengguna yang tersimpan di kolom `role` tabel `profiles`.
///
/// Nilai database memakai huruf kecil dengan garis bawah (`orang_tua`), sesuai
/// kesepakatan skema Supabase di `docs/ARCHITECTURE.md`.
enum UserRole {
  orangTua('orang_tua', 'Orang Tua', 'Mencari pengajar dan memantau belajar anak'),
  pengajar('pengajar', 'Mahasiswa Pengajar', 'Mengajar dan mengisi laporan sesi'),
  admin('admin', 'Admin', 'Memverifikasi pengajar');

  const UserRole(this.dbValue, this.label, this.description);

  /// Nilai yang disimpan di database dan di metadata Supabase Auth.
  final String dbValue;

  /// Label yang tampil di layar.
  final String label;

  /// Penjelasan singkat peran, dipakai di layar Register.
  final String description;

  /// Peran yang boleh dipilih sendiri saat mendaftar.
  ///
  /// Admin tidak bisa mendaftar dari aplikasi; akun admin dibuat manual lewat
  /// dashboard Supabase agar tidak ada orang luar yang memberi akses ke dirinya.
  static const List<UserRole> selectable = [orangTua, pengajar];

  /// Membaca nilai dari database dengan aman.
  ///
  /// Nilai yang tidak dikenal (misalnya data lama) dianggap [UserRole.orangTua]
  /// supaya aplikasi tidak crash karena data tak terduga.
  static UserRole fromDbValue(Object? value) {
    final normalized = value?.toString().trim().toLowerCase();
    for (final role in UserRole.values) {
      if (role.dbValue == normalized) return role;
    }
    return UserRole.orangTua;
  }
}
