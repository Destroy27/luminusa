import 'package:flutter/material.dart';

/// Navigasi bawah kapsul untuk layar admin: Beranda, Verifikasi, Profil.
///
/// Bentuk, ukuran, dan warnanya sama dengan kapsul akun orang tua di
/// `home_screen.dart`. Sementara berupa salinan lokal karena kapsul bersama di
/// `lib/widgets/` hanya boleh dibuat lewat PR dan izin pemiliknya.
class AdminCapsuleNavigationBar extends StatelessWidget {
  const AdminCapsuleNavigationBar({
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
            for (var index = 0; index < _destinations.length; index++)
              Expanded(
                child: _CapsuleNavigationItem(
                  destination: _destinations[index],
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

class _CapsuleNavigationItem extends StatelessWidget {
  const _CapsuleNavigationItem({
    required this.destination,
    required this.selected,
    required this.onTap,
  });

  final _CapsuleDestination destination;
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

class _CapsuleDestination {
  const _CapsuleDestination({
    required this.label,
    required this.tooltip,
    required this.icon,
  });

  final String label;
  final String tooltip;
  final IconData icon;
}

const List<_CapsuleDestination> _destinations = [
  _CapsuleDestination(
    label: 'Beranda',
    tooltip: 'Beranda',
    icon: Icons.home_outlined,
  ),
  _CapsuleDestination(
    label: 'Verifikasi',
    tooltip: 'Verifikasi Pengajar',
    icon: Icons.verified_user_outlined,
  ),
  _CapsuleDestination(
    label: 'Profil',
    tooltip: 'Profil Saya',
    icon: Icons.person_outline,
  ),
];
