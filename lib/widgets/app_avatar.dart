import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// Avatar bulat berisi inisial nama, tanpa perlu foto.
///
/// Contoh: "Kak Putu Dewi" menjadi "PD". Sapaan "Kak" di depan nama dilewati.
class AppAvatar extends StatelessWidget {
  const AppAvatar({super.key, required this.name, this.size = 48});

  final String name;
  final double size;

  /// Dua huruf awal dari dua kata pertama nama (tanpa sapaan "Kak").
  static String initialsOf(String name) {
    final words = name
        .trim()
        .split(RegExp(r'\s+'))
        .where((word) => word.isNotEmpty)
        .toList();
    if (words.length > 1 && words.first.toLowerCase() == 'kak') {
      words.removeAt(0);
    }
    if (words.isEmpty) return '?';
    return words.take(2).map((word) => word[0].toUpperCase()).join();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: const BoxDecoration(
        color: AppColors.accent,
        shape: BoxShape.circle,
      ),
      child: Text(
        initialsOf(name),
        style: TextStyle(
          color: AppColors.onAccent,
          fontSize: size * 0.33,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }
}
