import 'package:flutter/material.dart';

/// Palet warna Luminusa, mengikuti brand board (logo, palet, dan mockup).
/// Semua warna dikumpulkan di sini supaya perubahan tema cukup di satu tempat.
/// Tema lengkap dipasang lewat [ThemeData] di `app_theme.dart`.
class AppColors {
  const AppColors._();

  // ---- Warna brand (persis seperti di brand board) ----

  /// Luminusa Blue.
  static const Color brandBlue = Color(0xFF4A7BFF);

  /// Luminusa Purple, ujung gradien pada logo dan banner.
  static const Color brandPurple = Color(0xFFA855F7);

  /// Luminusa Gold, untuk bintang, rating, dan aksen.
  static const Color brandGold = Color(0xFFFBBF24);

  /// Soft White, latar halaman.
  static const Color softWhite = Color(0xFFF8FAFF);

  /// Deep Navy, teks utama dan latar gelap.
  static const Color deepNavy = Color(0xFF1E1B4B);

  // ---- Warna aksi (diturunkan dari brandBlue) ----
  // Putih di atas #4A7BFF hanya berkontras sekitar 3,8:1, di bawah batas 4,5:1
  // untuk teks kecil. Tombol, tautan, dan teks biru memakai biru yang sedikit
  // lebih tua ini. Untuk memakai biru brand apa adanya, ganti nilai [primary].

  static const Color primary = Color(0xFF3563E9);

  /// Biru tua untuk teks di atas chip atau latar terang.
  static const Color primaryDark = Color(0xFF2748C4);

  /// Biru brand, untuk ikon, gradien, dan aksen besar.
  static const Color primaryLight = brandBlue;

  // ---- Alias lama ----
  // Kode slice lain masih memanggil `AppColors.navy*`. Nama dipertahankan agar
  // tidak ada file milik anggota lain yang perlu diubah. Pakai nama baru di
  // atas untuk kode baru.
  static const Color navy = primary;
  static const Color navyDark = deepNavy;
  static const Color navyLight = brandPurple;

  // ---- Latar dan permukaan ----

  static const Color background = softWhite;
  static const Color surface = Colors.white;

  /// Latar chip, banner informasi, dan ikon menu. Tint biru muda.
  static const Color infoSurface = Color(0xFFE8EEFF);

  // ---- Teks ----

  static const Color textPrimary = deepNavy;
  static const Color textSecondary = Color(0xFF5B5F82);

  // ---- Garis dan pembatas ----

  static const Color border = Color(0xFFD9E1F5);
  static const Color cardBorder = Color(0xFFE6EBF8);
  static const Color divider = Color(0xFFE6EBF8);
  static const Color inputBorder = Color(0xFFC5CFEA);

  // ---- Aksen ----

  /// Latar avatar inisial dan teks di atasnya.
  static const Color accent = brandGold;
  static const Color onAccent = deepNavy;

  /// Ikon bintang rating.
  static const Color star = brandGold;

  // ---- Status ----

  static const Color success = Color(0xFF14632F);
  static const Color warning = Color(0xFF9A6400);
  static const Color danger = Color(0xFFB3261E);

  static const Color successSurface = Color(0xFFE8F5EE);
  static const Color dangerSurface = Color(0xFFFDECEA);
  static const Color warningSurface = Color(0xFFFFF3DC);
}
