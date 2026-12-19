import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/user_profile.dart';
import '../../providers/auth_provider.dart';
import '../../routes/app_routes.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_spacing.dart';
import '../../widgets/app_card.dart';
import '../../widgets/state_views.dart';
import 'admin_scaffold.dart';

/// Beranda admin: sapaan, menu admin, dan kapsul empat tab.
///
/// Dipakai sebagai ganti `HomeScreen` untuk akun admin supaya semua layar
/// admin memakai navigasi kapsul yang sama.
class AdminHomeScreen extends StatelessWidget {
  const AdminHomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<AuthProvider>();
    final profile = provider.profile;

    if (profile == null) {
      return const Scaffold(
        body: LoadingView(message: 'Menyiapkan beranda...'),
      );
    }

    return AdminScaffold(
      tab: AdminTab.beranda,
      title: 'Luminusa',
      actions: [_buildAccountMenu(context)],
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.md),
        children: [
          _GreetingCard(profile: profile),
          const SizedBox(height: AppSpacing.lg),
          Text('Menu admin', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: AppSpacing.sm),
          AppMenuTile(
            icon: Icons.verified_user_outlined,
            title: 'Verifikasi pengajar',
            subtitle: 'Tinjau KTM dan referensi mahasiswa pengajar',
            onTap: () => openAdminTab(
              context,
              AdminTab.verifikasi,
              current: AdminTab.beranda,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          AppMenuTile(
            icon: Icons.groups_outlined,
            title: 'Daftar pengguna',
            subtitle: 'Lihat performa dan status akun semua pengguna',
            onTap: () => openAdminTab(
              context,
              AdminTab.pengguna,
              current: AdminTab.beranda,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          if (!provider.isConfigured)
            InlineMessage(message: provider.setupHint, kind: MessageKind.info),
        ],
      ),
    );
  }

  Widget _buildAccountMenu(BuildContext context) {
    return PopupMenuButton<String>(
      tooltip: 'Menu akun',
      icon: const Icon(Icons.account_circle_outlined),
      onSelected: (value) {
        if (value == 'profile') {
          Navigator.of(context).pushNamed(AppRoutes.profile);
        } else if (value == 'signout') {
          _confirmSignOut(context);
        }
      },
      itemBuilder: (context) => const [
        PopupMenuItem(
          value: 'profile',
          child: ListTile(
            contentPadding: EdgeInsets.zero,
            leading: Icon(Icons.person_outline),
            title: Text('Profil saya'),
          ),
        ),
        PopupMenuItem(
          value: 'signout',
          child: ListTile(
            contentPadding: EdgeInsets.zero,
            leading: Icon(Icons.logout),
            title: Text('Keluar'),
          ),
        ),
      ],
    );
  }

  Future<void> _confirmSignOut(BuildContext context) async {
    final provider = context.read<AuthProvider>();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Keluar dari akun?'),
        content: const Text(
          'Anda perlu masuk lagi untuk mengelola pengguna dan verifikasi pengajar.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Batal'),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Keluar'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      await provider.signOut();
    }
  }
}

class _GreetingCard extends StatelessWidget {
  const _GreetingCard({required this.profile});

  final UserProfile profile;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
        gradient: const LinearGradient(
          colors: [AppColors.navyDark, AppColors.navy, AppColors.navyLight],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Halo, ${profile.firstName}',
            style: theme.textTheme.headlineSmall?.copyWith(color: Colors.white),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            'Kelola verifikasi pengajar dan akun pengguna hari ini.',
            style: theme.textTheme.bodyMedium?.copyWith(
              color: Colors.white.withValues(alpha: 0.85),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.16),
              borderRadius: BorderRadius.circular(999),
            ),
            child: const Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.badge_outlined, size: 14, color: Colors.white),
                SizedBox(width: AppSpacing.xs),
                Text(
                  'Admin',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
