import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/user_profile.dart';
import '../../models/user_role.dart';
import '../../providers/auth_provider.dart';
import '../../routes/app_routes.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_spacing.dart';
import '../../widgets/app_card.dart';
import '../../widgets/state_views.dart';

/// Beranda setelah masuk. Isi menu menyesuaikan peran pengguna.
///
/// Fitur milik slice lain ditandai "Segera hadir" dan belum dibuat di tahap ini
/// (T01, T05, T06).
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _selectedIndex = 0;

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<AuthProvider>();
    final profile = provider.profile;

    if (profile == null) {
      return const Scaffold(
        body: LoadingView(message: 'Menyiapkan beranda...'),
      );
    }

    final entries = _menuFor(profile.role);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Luminusa'),
        actions: [
          PopupMenuButton<String>(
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
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.md),
        children: [
          _GreetingCard(profile: profile),
          const SizedBox(height: AppSpacing.lg),
          Text('Menu utama', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: AppSpacing.sm),
          for (final entry in entries) ...[
            AppMenuTile(
              icon: entry.icon,
              title: entry.title,
              subtitle: entry.subtitle,
              badge: entry.taskId == null ? null : 'Segera',
              onTap: () {
                if (entry.route != null) {
                  Navigator.of(context).pushNamed(
                    entry.route!,
                    arguments: entry.route == AppRoutes.parentBookings
                        ? profile.id
                        : null,
                  );
                  return;
                }
                ScaffoldMessenger.of(context)
                  ..hideCurrentSnackBar()
                  ..showSnackBar(
                    SnackBar(
                      content: Text(
                        '${entry.title} dikerjakan pada tahap ${entry.taskId}.',
                      ),
                    ),
                  );
              },
            ),
            const SizedBox(height: AppSpacing.sm),
          ],
          const SizedBox(height: AppSpacing.md),
          if (!provider.isConfigured)
            InlineMessage(message: provider.setupHint, kind: MessageKind.info),
        ],
      ),
      bottomNavigationBar: RoleNavigationBar(
        role: profile.role,
        selectedIndex: _selectedIndex,
        onDestinationSelected: _onDestinationSelected,
      ),
    );
  }

  Future<void> _onDestinationSelected(int index) async {
    if (index == _selectedIndex) return;

    final profile = context.read<AuthProvider>().profile;
    if (profile == null) return;

    if (index == 0) {
      setState(() => _selectedIndex = 0);
      return;
    }

    setState(() => _selectedIndex = index);

    if (profile.role == UserRole.admin) {
      await Navigator.of(context).pushNamed(AppRoutes.adminVerification);
    } else {
      await Navigator.of(context).pushNamed(AppRoutes.profile);
    }

    if (mounted) setState(() => _selectedIndex = 0);
  }

  Future<void> _confirmSignOut(BuildContext context) async {
    final provider = context.read<AuthProvider>();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Keluar dari akun?'),
        content: const Text(
          'Anda perlu masuk lagi untuk membuka pesanan dan laporan belajar.',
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

  List<_MenuEntry> _menuFor(UserRole role) {
    switch (role) {
      case UserRole.orangTua:
        return const [
          _MenuEntry(
            icon: Icons.search,
            title: 'Cari pengajar',
            subtitle: 'Temukan mahasiswa pengajar di sekitar rumah',
            route: AppRoutes.teacherSearch,
          ),
          _MenuEntry(
            icon: Icons.event_note_outlined,
            title: 'Pesanan saya',
            subtitle: 'Pantau status sesi belajar anak',
            route: AppRoutes.parentBookings,
          ),
          _MenuEntry(
            icon: Icons.insights_outlined,
            title: 'Laporan belajar',
            subtitle: 'Baca catatan perkembangan setelah tiap sesi',
            taskId: 'T23',
          ),
          _MenuEntry(
            icon: Icons.quiz_outlined,
            title: 'Bank soal & latihan',
            subtitle: 'Latihan singkat per mata pelajaran',
            taskId: 'T25',
          ),
          _MenuEntry(
            icon: Icons.person_outline,
            title: 'Profil saya',
            subtitle: 'Data akun dan peran',
            route: AppRoutes.profile,
          ),
        ];
      case UserRole.pengajar:
        return const [
          _MenuEntry(
            icon: Icons.assignment_outlined,
            title: 'Profil & verifikasi',
            subtitle: 'Lengkapi bio, mapel, tarif, dan unggah KTM',
            route: AppRoutes.teacherProfileForm,
          ),
          _MenuEntry(
            icon: Icons.mark_email_unread_outlined,
            title: 'Pesanan masuk',
            subtitle: 'Terima atau tolak permintaan sesi',
            taskId: 'T19',
          ),
          _MenuEntry(
            icon: Icons.edit_note_outlined,
            title: 'Isi laporan sesi',
            subtitle: 'Catat perkembangan belajar anak',
            taskId: 'T22',
          ),
          _MenuEntry(
            icon: Icons.star_outline,
            title: 'Ulasan orang tua',
            subtitle: 'Lihat penilaian setelah sesi selesai',
            taskId: 'T15',
          ),
          _MenuEntry(
            icon: Icons.person_outline,
            title: 'Profil saya',
            subtitle: 'Data akun dan status verifikasi',
            route: AppRoutes.profile,
          ),
        ];
      case UserRole.admin:
        return const [
          _MenuEntry(
            icon: Icons.verified_user_outlined,
            title: 'Verifikasi pengajar',
            subtitle: 'Tinjau KTM dan referensi mahasiswa pengajar',
            route: AppRoutes.adminVerification,
          ),
          _MenuEntry(
            icon: Icons.groups_outlined,
            title: 'Daftar pengguna',
            subtitle: 'Lihat seluruh akun terdaftar',
            taskId: 'T09',
          ),
        ];
    }
  }
}

/// Navigasi bawah dasar yang menyesuaikan peran pengguna (T04).
class RoleNavigationBar extends StatelessWidget {
  const RoleNavigationBar({
    super.key,
    required this.role,
    required this.selectedIndex,
    required this.onDestinationSelected,
  });

  final UserRole role;
  final int selectedIndex;
  final ValueChanged<int> onDestinationSelected;

  @override
  Widget build(BuildContext context) {
    final isAdmin = role == UserRole.admin;

    return NavigationBar(
      selectedIndex: selectedIndex,
      onDestinationSelected: onDestinationSelected,
      destinations: [
        const NavigationDestination(
          icon: Icon(Icons.home_outlined),
          selectedIcon: Icon(Icons.home),
          label: 'Beranda',
        ),
        NavigationDestination(
          icon: Icon(
            isAdmin ? Icons.verified_user_outlined : Icons.person_outline,
          ),
          selectedIcon: Icon(isAdmin ? Icons.verified_user : Icons.person),
          label: isAdmin ? 'Verifikasi' : 'Profil',
        ),
      ],
    );
  }
}

class _MenuEntry {
  const _MenuEntry({
    required this.icon,
    required this.title,
    required this.subtitle,
    this.route,
    this.taskId,
  });

  final IconData icon;
  final String title;
  final String subtitle;

  /// Rute yang sudah tersedia. `null` berarti fitur belum dibuat.
  final String? route;

  /// ID task pemilik fitur, dipakai di pesan "Segera hadir".
  final String? taskId;
}

class _GreetingCard extends StatelessWidget {
  const _GreetingCard({required this.profile});

  final UserProfile profile;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isPengajar = profile.role == UserRole.pengajar;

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
            isPengajar
                ? 'Siap mendampingi anak belajar hari ini?'
                : 'Mau cari pendamping belajar untuk anak hari ini?',
            style: theme.textTheme.bodyMedium?.copyWith(
              color: Colors.white.withValues(alpha: 0.85),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: [
              _Pill(label: profile.role.label, icon: Icons.badge_outlined),
              if (isPengajar)
                _Pill(
                  label: profile.isVerified
                      ? 'Terverifikasi'
                      : 'Belum terverifikasi',
                  icon: profile.isVerified
                      ? Icons.verified_outlined
                      : Icons.hourglass_empty,
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Pill extends StatelessWidget {
  const _Pill({required this.label, required this.icon});

  final String label;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm + 2,
        vertical: AppSpacing.xs + 2,
      ),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: Colors.white),
          const SizedBox(width: AppSpacing.xs),
          Text(
            label,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
