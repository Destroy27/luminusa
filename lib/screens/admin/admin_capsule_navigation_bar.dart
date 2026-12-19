import 'package:flutter/material.dart';

import 'admin_scaffold.dart';

/// Navigasi bawah kapsul untuk layar admin: Beranda, Verifikasi, Pengguna,
/// Profil.
///
/// Bentuk, ukuran, dan warnanya sama dengan kapsul akun orang tua di
/// `home_screen.dart`. Sementara berupa salinan lokal karena kapsul bersama di
/// `lib/widgets/` hanya boleh dibuat lewat PR dan izin pemiliknya.
class AdminCapsuleNavigationBar extends StatelessWidget {
  const AdminCapsuleNavigationBar({
    super.key,
    required this.selected,
    required this.onTabSelected,
  });

  final AdminTab selected;
  final ValueChanged<AdminTab> onTabSelected;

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
            for (final tab in AdminTab.values)
              Expanded(
                child: _CapsuleNavigationItem(
                  tab: tab,
                  selected: selected == tab,
                  onTap: () => onTabSelected(tab),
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
    required this.tab,
    required this.selected,
    required this.onTap,
  });

  final AdminTab tab;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final foreground = selected
        ? theme.colorScheme.primary
        : theme.colorScheme.onSurfaceVariant;

    return Tooltip(
      message: tab.tooltip,
      child: Semantics(
        button: true,
        selected: selected,
        label: tab.tooltip,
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
                Icon(tab.icon, size: 20, color: foreground),
                const SizedBox(height: 3),
                Text(
                  tab.label,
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
