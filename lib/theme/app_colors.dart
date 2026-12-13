import 'package:flutter/material.dart';

/// Palet warna Luminusa: navy sebagai warna utama, putih sebagai latar.
///
/// Semua warna dikumpulkan di sini supaya perubahan tema cukup di satu tempat.
/// Tema lengkap dipasang lewat [ThemeData] di `app_theme.dart`.
class AppColors {
  const AppColors._();

  /// Navy utama untuk AppBar, tombol utama, dan teks judul.
  static const Color navy = Color(0xFF0B2545);

  /// Navy lebih gelap untuk status bar dan header.
  static const Color navyDark = Color(0xFF061A33);

  /// Navy muda untuk aksen, ikon sekunder, dan garis fokus.
  static const Color navyLight = Color(0xFF2E5A94);

  /// Latar halaman yang lembut agar kartu putih tetap terlihat.
  static const Color background = Color(0xFFF5F7FB);

  static const Color surface = Colors.white;

  /// Teks utama.
  static const Color textPrimary = Color(0xFF10233D);

  /// Teks penjelas, hint, dan label.
  static const Color textSecondary = Color(0xFF5A6B80);

  static const Color border = Color(0xFFDCE3EC);

  static const Color success = Color(0xFF1B7F4B);
  static const Color warning = Color(0xFF9A6400);
  static const Color danger = Color(0xFFB3261E);

  /// Latar lembut untuk banner informasi dan pesan error.
  static const Color infoSurface = Color(0xFFEAF1FA);
  static const Color dangerSurface = Color(0xFFFDECEA);
  static const Color successSurface = Color(0xFFE8F5EE);
}
