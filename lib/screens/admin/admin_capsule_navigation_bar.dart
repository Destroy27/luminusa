import 'dart:ui';

import 'package:flutter/material.dart';

import '../../theme/app_colors.dart';
import 'admin_scaffold.dart';

/// Navigasi bawah kapsul bergaya iOS (frosted pill) untuk layar admin:
/// Beranda, Pengguna, dan Profil.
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
    final radius = BorderRadius.circular(999);

    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
        child: Container(
          decoration: BoxDecoration(
            borderRadius: radius,
            boxShadow: [
              BoxShadow(
                color: AppColors.deepNavy.withValues(alpha: 0.09),
                blurRadius: 22,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: radius,
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
              child: Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: AppColors.surface.withValues(alpha: 0.88),
                  borderRadius: radius,
                  border: Border.all(color: AppColors.cardBorder),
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
            ),
          ),
        ),
      ),
    );
  }
}

class _CapsuleNavigationItem extends StatefulWidget {
  const _CapsuleNavigationItem({
    required this.tab,
    required this.selected,
    required this.onTap,
  });

  final AdminTab tab;
  final bool selected;
  final VoidCallback onTap;

  @override
  State<_CapsuleNavigationItem> createState() => _CapsuleNavigationItemState();
}

class _CapsuleNavigationItemState extends State<_CapsuleNavigationItem> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final animDuration = reduceMotion
        ? Duration.zero
        : const Duration(milliseconds: 220);
    final foreground = widget.selected
        ? AppColors.primary
        : AppColors.textSecondary;

    return Tooltip(
      message: widget.tab.tooltip,
      child: Semantics(
        button: true,
        selected: widget.selected,
        label: widget.tab.tooltip,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapDown: (_) => setState(() => _pressed = true),
          onTapCancel: () => setState(() => _pressed = false),
          onTapUp: (_) => setState(() => _pressed = false),
          onTap: widget.onTap,
          child: AnimatedScale(
            scale: _pressed && !reduceMotion ? 0.94 : 1.0,
            duration: reduceMotion
                ? Duration.zero
                : const Duration(milliseconds: 120),
            curve: Curves.easeOutCubic,
            child: AnimatedContainer(
              duration: animDuration,
              curve: Curves.easeOutCubic,
              constraints: const BoxConstraints(minHeight: 48),
              padding: const EdgeInsets.symmetric(vertical: 7, horizontal: 4),
              decoration: BoxDecoration(
                color: widget.selected
                    ? AppColors.infoSurface
                    : Colors.transparent,
                borderRadius: BorderRadius.circular(999),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  AnimatedSwitcher(
                    duration: animDuration,
                    child: Icon(
                      widget.selected
                          ? widget.tab.selectedIcon
                          : widget.tab.icon,
                      key: ValueKey<bool>(widget.selected),
                      size: 21,
                      color: foreground,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    widget.tab.label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: foreground,
                      fontSize: 11,
                      fontWeight: widget.selected
                          ? FontWeight.w700
                          : FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
