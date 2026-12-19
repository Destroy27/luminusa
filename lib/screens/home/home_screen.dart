import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/user_profile.dart';
import '../../models/user_role.dart';
import '../../providers/auth_provider.dart';
import '../../routes/app_router.dart';
import '../../routes/app_routes.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_spacing.dart';
import '../../widgets/app_card.dart';
import '../../widgets/state_views.dart';
import '../admin/admin_home_screen.dart';
import '../profile/profile_screen.dart';

/// Akar navigasi setelah masuk; orang tua memakai capsule nav lima tab.
///
/// Fitur milik slice lain ditandai "Segera hadir" dan belum dibuat di tahap ini
/// (T01, T05, T06).
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final GlobalKey<NavigatorState> _parentNavigatorKey =
      GlobalKey<NavigatorState>();

  late final _ParentTabNavigationObserver _parentTabNavigationObserver =
      _ParentTabNavigationObserver(_handleParentRouteChange);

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

    if (profile.role == UserRole.orangTua) {
      return _buildParentShell(profile);
    }

    if (profile.role == UserRole.admin) {
      return const AdminHomeScreen();
    }

    final entries = _menuFor(profile.role);

    return Scaffold(
      appBar: AppBar(
        title: Semantics(
          label: 'Luminusa',
          image: true,
          child: Image.asset(
            'assets/logo/logo_header.png',
            height: 30,
            fit: BoxFit.contain,
          ),
        ),
        actions: [_buildAccountMenu()],
      ),
      body: profile.role == UserRole.pengajar && _selectedIndex == 1
          ? const ProfileScreen(asTeacherTab: true, showAppBar: false)
          : ListView(
              padding: const EdgeInsets.all(AppSpacing.md),
              children: [
                _GreetingCard(profile: profile),
                const SizedBox(height: AppSpacing.lg),
                Text(
                  'Menu utama',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: AppSpacing.sm),
                LayoutBuilder(
                  builder: (context, constraints) {
                    final crossAxisCount = constraints.maxWidth >= 600 ? 3 : 2;
                    return GridView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: entries.length,
                      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: crossAxisCount,
                        crossAxisSpacing: AppSpacing.sm,
                        mainAxisSpacing: AppSpacing.sm,
                        childAspectRatio: 1.35,
                      ),
                      itemBuilder: (context, index) {
                        final entry = entries[index];
                        return _TeacherMenuCard(
                          entry: entry,
                          onTap: () {
                            if (entry.route != null) {
                              if (profile.role == UserRole.pengajar &&
                                  entry.route == AppRoutes.profile) {
                                setState(() => _selectedIndex = 1);
                                return;
                              }
                              Navigator.of(context).pushNamed(
                                entry.route!,
                                arguments:
                                    entry.route == AppRoutes.parentBookings ||
                                        entry.route ==
                                            AppRoutes.teacherBookings ||
                                        entry.route ==
                                            AppRoutes.teacherReportForm ||
                                        entry.route ==
                                            AppRoutes.teacherReviews ||
                                        entry.route == AppRoutes.teacherPractice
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
                                    '${entry.title} belum tersedia.',
                                  ),
                                ),
                              );
                          },
                        );
                      },
                    );
                  },
                ),
                const SizedBox(height: AppSpacing.md),
                if (!provider.isConfigured)
                  InlineMessage(
                    message: provider.setupHint,
                    kind: MessageKind.info,
                  ),
              ],
            ),
      bottomNavigationBar: RoleNavigationBar(
        role: profile.role,
        selectedIndex: _selectedIndex,
        onDestinationSelected: _onDestinationSelected,
      ),
    );
  }

  Widget _buildParentShell(UserProfile profile) {
    return Scaffold(
      appBar: AppBar(
        title: Semantics(
          label: 'Luminusa',
          image: true,
          child: Image.asset(
            'assets/logo/logo_header.png',
            height: 30,
            fit: BoxFit.contain,
          ),
        ),
        actions: [_buildAccountMenu()],
      ),
      body: Column(
        children: [
          if (_selectedIndex < 4 &&
              _selectedIndex != 1 &&
              _selectedIndex != 2 &&
              _selectedIndex != 3)
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.md,
                AppSpacing.md,
                AppSpacing.md,
                AppSpacing.sm,
              ),
              child: _GreetingCard(profile: profile, compact: true),
            ),
          Expanded(
            child: Navigator(
              key: _parentNavigatorKey,
              initialRoute: AppRoutes.teacherSearch,
              onGenerateInitialRoutes: (navigator, initialRoute) => [
                AppRouter.onGenerateRoute(RouteSettings(name: initialRoute)),
              ],
              onGenerateRoute: AppRouter.onGenerateRoute,
              observers: [_parentTabNavigationObserver],
            ),
          ),
        ],
      ),
      bottomNavigationBar: ParentCapsuleNavigationBar(
        selectedIndex: _selectedIndex,
        onDestinationSelected: (index) {
          _selectParentDestination(index, profile.id);
        },
      ),
    );
  }

  Widget _buildAccountMenu() {
    return IconButton(
      tooltip: 'Keluar',
      onPressed: () => _confirmSignOut(context),
      icon: const Icon(Icons.logout),
    );
  }

  Future<void> _onDestinationSelected(int index) async {
    final profile = context.read<AuthProvider>().profile;
    if (profile == null) return;

    if (index == _selectedIndex) return;

    if (index == 0) {
      setState(() => _selectedIndex = 0);
      return;
    }

    setState(() => _selectedIndex = index);

    if (profile.role == UserRole.pengajar) {
      return;
    }

    if (profile.role == UserRole.admin) {
      await Navigator.of(context).pushNamed(AppRoutes.adminVerification);
    } else {
      await Navigator.of(context).pushNamed(AppRoutes.profile);
    }

    if (mounted) setState(() => _selectedIndex = 0);
  }

  void _handleParentRouteChange(String? routeName) {
    if (!mounted || routeName == null) return;

    final index = _parentDestinations.indexWhere(
      (destination) => destination.route == routeName,
    );
    if (index == -1 || index == _selectedIndex) return;

    setState(() => _selectedIndex = index);
  }

  Future<void> _selectParentDestination(int index, String parentId) async {
    if (index < 0 || index >= _parentDestinations.length) return;

    final navigator = _parentNavigatorKey.currentState;
    if (navigator == null) return;

    navigator.popUntil((route) => route.isFirst);

    final destination = _parentDestinations[index];
    setState(() => _selectedIndex = index);
    if (index == 0) return;

    await navigator.pushNamed(
      destination.route,
      arguments:
          destination.route == AppRoutes.parentBookings ||
              destination.route == AppRoutes.parentReports ||
              destination.route == AppRoutes.practice
          ? parentId
          : destination.route == AppRoutes.profile
          ? false
          : null,
    );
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
        return const [];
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
            route: AppRoutes.teacherBookings,
          ),
          _MenuEntry(
            icon: Icons.edit_note_outlined,
            title: 'Isi laporan sesi',
            subtitle: 'Catat perkembangan belajar anak',
            route: AppRoutes.teacherReportForm,
          ),
          _MenuEntry(
            icon: Icons.star_outline,
            title: 'Ulasan orang tua',
            subtitle: 'Baca penilaian dan komentar dari orang tua',
            route: AppRoutes.teacherReviews,
          ),
          _MenuEntry(
            icon: Icons.quiz_outlined,
            title: 'Kelola latihan',
            subtitle: 'Buat soal, kirim latihan, dan pantau hasilnya',
            route: AppRoutes.teacherPractice,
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
            subtitle: 'Lihat performa dan status akun semua pengguna',
            route: AppRoutes.adminUsers,
          ),
        ];
    }
  }
}

class ParentCapsuleNavigationBar extends StatelessWidget {
  const ParentCapsuleNavigationBar({
    super.key,
    required this.selectedIndex,
    required this.onDestinationSelected,
  });

  final int selectedIndex;
  final ValueChanged<int> onDestinationSelected;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return SafeArea(
      top: false,
      child: Container(
        margin: const EdgeInsets.fromLTRB(12, 4, 12, 10),
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
        decoration: BoxDecoration(
          color: theme.colorScheme.surface,
          borderRadius: BorderRadius.circular(999),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.12),
              blurRadius: 18,
              offset: const Offset(0, 5),
            ),
          ],
        ),
        child: Row(
          children: [
            for (var index = 0; index < _parentDestinations.length; index++)
              Expanded(
                child: _ParentNavigationItem(
                  destination: _parentDestinations[index],
                  selected: selectedIndex == index,
                  onTap: () => onDestinationSelected(index),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _ParentNavigationItem extends StatelessWidget {
  const _ParentNavigationItem({
    required this.destination,
    required this.selected,
    required this.onTap,
  });

  final _ParentDestination destination;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final foreground = selected
        ? theme.colorScheme.primary
        : theme.colorScheme.onSurfaceVariant;

    return Tooltip(
      message: destination.tooltip,
      child: Semantics(
        button: true,
        selected: selected,
        label: destination.tooltip,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(999),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 2),
            decoration: BoxDecoration(
              color: selected
                  ? theme.colorScheme.primaryContainer
                  : Colors.transparent,
              borderRadius: BorderRadius.circular(999),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(destination.icon, size: 20, color: foreground),
                const SizedBox(height: 3),
                Text(
                  destination.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: foreground,
                    fontSize: 10,
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ParentDestination {
  const _ParentDestination({
    required this.route,
    required this.label,
    required this.tooltip,
    required this.icon,
  });

  final String route;
  final String label;
  final String tooltip;
  final IconData icon;
}

const List<_ParentDestination> _parentDestinations = [
  _ParentDestination(
    route: AppRoutes.teacherSearch,
    label: 'Cari',
    tooltip: 'Cari Pengajar',
    icon: Icons.search,
  ),
  _ParentDestination(
    route: AppRoutes.parentBookings,
    label: 'Riwayat',
    tooltip: 'Riwayat',
    icon: Icons.history,
  ),
  _ParentDestination(
    route: AppRoutes.parentReports,
    label: 'Laporan',
    tooltip: 'Laporan Belajar',
    icon: Icons.insights_outlined,
  ),
  _ParentDestination(
    route: AppRoutes.practice,
    label: 'Latihan',
    tooltip: 'Bank Soal & Latihan',
    icon: Icons.quiz_outlined,
  ),
  _ParentDestination(
    route: AppRoutes.profile,
    label: 'Profil',
    tooltip: 'Profil Saya',
    icon: Icons.person_outline,
  ),
];

class _ParentTabNavigationObserver extends NavigatorObserver {
  _ParentTabNavigationObserver(this.onRouteChanged);

  final ValueChanged<String?> onRouteChanged;

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) {
    super.didPush(route, previousRoute);
    onRouteChanged(route.settings.name);
  }

  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) {
    super.didPop(route, previousRoute);
    onRouteChanged(previousRoute?.settings.name);
  }

  @override
  void didReplace({Route<dynamic>? newRoute, Route<dynamic>? oldRoute}) {
    super.didReplace(newRoute: newRoute, oldRoute: oldRoute);
    onRouteChanged(newRoute?.settings.name);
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
  });

  final IconData icon;
  final String title;
  final String subtitle;

  /// Rute yang sudah tersedia. `null` berarti fitur belum dibuat.
  final String? route;
}

class _GreetingCard extends StatelessWidget {
  const _GreetingCard({required this.profile, this.compact = false});

  final UserProfile profile;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isPengajar = profile.role == UserRole.pengajar;

    if (compact) {
      return Container(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.sm,
          vertical: AppSpacing.xs,
        ),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
          border: Border.all(color: AppColors.cardBorder),
        ),
        child: Row(
          children: [
            Expanded(
              child: Text(
                'Halo, ${profile.firstName}',
                style: theme.textTheme.titleLarge?.copyWith(
                  color: AppColors.textPrimary,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            _Pill(label: profile.role.label, icon: Icons.badge_outlined),
          ],
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
        gradient: const LinearGradient(
          colors: [Color(0xFF4A7BFF), Color(0xFFA855F7)],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Halo, ${profile.firstName}',
            style: theme.textTheme.headlineSmall?.copyWith(color: Colors.white),
          ),
          if (!compact) ...[
            const SizedBox(height: AppSpacing.xs),
            Text(
              isPengajar
                  ? 'Siap mendampingi anak belajar hari ini?'
                  : 'Mau cari pendamping belajar untuk anak hari ini?',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: Colors.white.withValues(alpha: 0.85),
              ),
            ),
          ],
          SizedBox(height: compact ? AppSpacing.sm : AppSpacing.md),
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: [
              _Pill(label: profile.role.label, icon: Icons.badge_outlined),
              if (!compact && isPengajar)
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

class _TeacherMenuCard extends StatelessWidget {
  const _TeacherMenuCard({required this.entry, required this.onTap});

  final _MenuEntry entry;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return AppCard(
      padding: const EdgeInsets.all(AppSpacing.sm),
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: AppColors.infoSurface,
              borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
            ),
            child: Icon(entry.icon, color: AppColors.primary),
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            entry.title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.titleSmall?.copyWith(
              color: AppColors.textPrimary,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            entry.subtitle,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.bodySmall?.copyWith(
              color: AppColors.textSecondary,
              height: 1.25,
            ),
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
