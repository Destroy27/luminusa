/// Aturan validasi form yang dipakai bersama oleh layar Login dan Register.
///
/// Pesan sengaja ditulis singkat dan memberi tahu cara memperbaikinya, bukan
/// hanya mengatakan "tidak valid".
class Validators {
  const Validators._();

  static final RegExp _emailPattern = RegExp(
    r'^[\w.+-]+@[\w-]+\.[\w.-]{2,}$',
  );

  /// Minimal panjang kata sandi.
  ///
  /// Nilai ini sengaja 6 (bukan 8) agar mudah dinaikkan saat presentasi
  /// tanpa mengubah logika lain.
  static const int minPasswordLength = 6;

  static String? fullName(String? value) {
    final text = value?.trim() ?? '';
    if (text.isEmpty) return 'Nama lengkap wajib diisi.';
    if (text.length < 3) return 'Nama minimal 3 huruf.';
    return null;
  }

  static String? email(String? value) {
    final text = value?.trim() ?? '';
    if (text.isEmpty) return 'Email wajib diisi.';
    if (!_emailPattern.hasMatch(text)) {
      return 'Format email belum benar, contoh: nama@email.com';
    }
    return null;
  }

  static String? password(String? value) {
    final text = value ?? '';
    if (text.isEmpty) return 'Kata sandi wajib diisi.';
    if (text.length < minPasswordLength) {
      return 'Kata sandi minimal $minPasswordLength karakter.';
    }
    return null;
  }

  static String? confirmPassword(String? value, String password) {
    if ((value ?? '').isEmpty) return 'Ulangi kata sandi dulu.';
    if (value != password) return 'Kata sandi belum sama. Periksa lagi.';
    return null;
  }
}
