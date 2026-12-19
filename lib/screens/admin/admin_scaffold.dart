import 'package:flutter/material.dart';

import '../../routes/app_routes.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_spacing.dart';
import 'admin_capsule_navigation_bar.dart';

/// Tab navigasi bawah layar admin.
///
/// Beranda langsung menampilkan panel verifikasi pengajar sehingga tab bawah
/// cukup memuat tiga tujuan utama: Beranda, Pengguna, dan Profil.
enum AdminTab {
  beranda(
    'Beranda',
    'Beranda Verifikasi',
    Icons.verified_user_outlined,
    Icons.verified_user_rounded,
  ),
  pengguna(
    'Pengguna',
    'Daftar Pengguna',
    Icons.groups_outlined,
    Icons.groups_rounded,
  ),
  profil(
    'Profil',
    'Profil Saya',
    Icons.person_outline,
    Icons.person_rounded,
  );

  const AdminTab(this.label, this.tooltip, this.icon, this.selectedIcon);

  final String label;
  final String tooltip;
  final IconData icon;
  final IconData selectedIcon;
}

/// Membuka [tab] dari layar admin [current].
void openAdminTab(
  BuildContext context,
  AdminTab tab, {
  required AdminTab current,
}) {
  final navigator = Navigator.of(context);
  if (tab == AdminTab.beranda) {
    navigator.popUntil((route) => route.isFirst);
    return;
  }
  if (tab == current) return;

  switch (tab) {
    case AdminTab.beranda:
      navigator.popUntil((route) => route.isFirst);
    case AdminTab.profil:
      navigator.pushNamed(AppRoutes.profile);
    case AdminTab.pengguna:
      navigator.popUntil((route) => route.isFirst);
      navigator.pushNamed(AppRoutes.adminUsers);
  }
}

/// Kerangka layar admin: bilah atas bergaya ringkas, isi, dan kapsul tiga tab.
class AdminScaffold extends StatelessWidget {
  const AdminScaffold({
    super.key,
    required this.tab,
    required this.title,
    required this.body,
    this.actions,
    this.automaticallyImplyLeading = true,
  });

  final AdminTab tab;
  final String title;
  final Widget body;
  final List<Widget>? actions;

  /// Tombol kembali otomatis dimatikan untuk tab yang bisa dipindah lewat
  /// kapsul bawah, supaya navigasi tidak dobel.
  final bool automaticallyImplyLeading;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(title),
        actions: actions,
        automaticallyImplyLeading: automaticallyImplyLeading,
      ),
      body: body,
      bottomNavigationBar: AdminCapsuleNavigationBar(
        selected: tab,
        onTabSelected: (target) => openAdminTab(context, target, current: tab),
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
      (states) => states.contains(WidgetState.disabled)
          ? AppColors.textSecondary
          : color,
    ),
    backgroundColor: const WidgetStatePropertyAll(Colors.white),
    padding: const WidgetStatePropertyAll(
      EdgeInsets.symmetric(horizontal: AppSpacing.sm),
    ),
    side: WidgetStateProperty.resolveWith(
      (states) => BorderSide(
        color: states.contains(WidgetState.disabled) ? AppColors.border : color,
        width: 1.5,
      ),
    ),
  );
}
