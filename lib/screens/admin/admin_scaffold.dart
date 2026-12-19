import 'package:flutter/material.dart';

import '../../routes/app_routes.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_spacing.dart';
import 'admin_capsule_navigation_bar.dart';

/// Tab navigasi bawah layar admin.
///
/// Jumlah dan urutan tab selalu sama di semua layar admin, dan tab aktif
/// menyesuaikan layar yang sedang terbuka.
enum AdminTab {
  beranda(0, 'Beranda', 'Beranda', Icons.home_outlined),
  verifikasi(1, 'Verifikasi', 'Verifikasi Pengajar', Icons.verified_user_outlined),
  pengguna(2, 'Pengguna', 'Daftar Pengguna', Icons.groups_outlined),
  profil(3, 'Profil', 'Profil Saya', Icons.person_outline);

  const AdminTab(this.index, this.label, this.tooltip, this.icon);

  final int index;
  final String label;
  final String tooltip;
  final IconData icon;
}

/// Membuka [tab] dari layar admin [current].
///
/// Layar admin ditumpuk di atas beranda. Beranda menutup semua layar di
/// atasnya, Verifikasi dan Pengguna menutup layar admin lain lalu membuka
/// layar tujuan, dan Profil membuka halaman profil di atas layar sekarang.
void openAdminTab(
  BuildContext context,
  AdminTab tab, {
  required AdminTab current,
}) {
  if (tab == current) return;

  final navigator = Navigator.of(context);
  switch (tab) {
    case AdminTab.beranda:
      navigator.popUntil((route) => route.isFirst);
    case AdminTab.profil:
      navigator.pushNamed(AppRoutes.profile);
    case AdminTab.verifikasi:
    case AdminTab.pengguna:
      navigator.popUntil((route) => route.isFirst);
      navigator.pushNamed(
        tab == AdminTab.verifikasi
            ? AppRoutes.adminVerification
            : AppRoutes.adminUsers,
      );
  }
}

/// Kerangka layar admin: bilah atas, isi, dan kapsul empat tab yang sama.
class AdminScaffold extends StatelessWidget {
  const AdminScaffold({
    super.key,
    required this.tab,
    required this.title,
    required this.body,
    this.actions,
  });

  /// Tab yang aktif, yaitu tab layar ini.
  final AdminTab tab;
  final String title;
  final Widget body;
  final List<Widget>? actions;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(title), actions: actions),
      body: body,
      bottomNavigationBar: AdminCapsuleNavigationBar(
        selected: tab,
        onTabSelected: (target) =>
            openAdminTab(context, target, current: tab),
      ),
    );
  }
}

/// Gaya tombol garis (outlined) dengan warna bebas, dipakai tombol aksi admin
/// seperti Tolak, Suspend, dan Daftar hitam. Saat nonaktif, warnanya memudar.
ButtonStyle? adminOutlinedStyle(BuildContext context, Color color) {
  final base = Theme.of(context).outlinedButtonTheme.style;

  return base?.copyWith(
    foregroundColor: WidgetStateProperty.resolveWith(
      (states) =>
          states.contains(WidgetState.disabled)
              ? AppColors.textSecondary
              : color,
    ),
    backgroundColor: const WidgetStatePropertyAll(Colors.white),
    padding: const WidgetStatePropertyAll(
      EdgeInsets.symmetric(horizontal: AppSpacing.sm),
    ),
    side: WidgetStateProperty.resolveWith(
      (states) => BorderSide(
        color: states.contains(WidgetState.disabled)
            ? AppColors.border
            : color,
        width: 1.5,
      ),
    ),
  );
}
