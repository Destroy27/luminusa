import 'package:flutter/material.dart';

import '../models/user_role.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';

/// Pemilih peran saat mendaftar: Orang Tua atau Mahasiswa Pengajar.
///
/// Admin tidak ditampilkan karena akun admin dibuat manual oleh tim lewat
/// dashboard Supabase.
class RoleSelector extends StatelessWidget {
  const RoleSelector({
    super.key,
    required this.selected,
    required this.onChanged,
    this.roles = UserRole.selectable,
  });

  final UserRole? selected;
  final ValueChanged<UserRole> onChanged;
  final List<UserRole> roles;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Daftar sebagai', style: theme.textTheme.titleMedium),
        const SizedBox(height: AppSpacing.sm),
        Row(
          children: [
            for (final role in roles) ...[
              Expanded(
                child: _RoleTile(
                  role: role,
                  isSelected: selected == role,
                  onTap: () => onChanged(role),
                ),
              ),
              if (role != roles.last) const SizedBox(width: AppSpacing.sm),
            ],
          ],
        ),
      ],
    );
  }
}

class _RoleTile extends StatelessWidget {
  const _RoleTile({
    required this.role,
    required this.isSelected,
    required this.onTap,
  });

  final UserRole role;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final icon = switch (role) {
      UserRole.orangTua => Icons.family_restroom_outlined,
      UserRole.pengajar => Icons.school_outlined,
      UserRole.admin => Icons.admin_panel_settings_outlined,
    };

    return Semantics(
      selected: isSelected,
      button: true,
      label: 'Peran ${role.label}',
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          padding: const EdgeInsets.all(AppSpacing.md),
          decoration: BoxDecoration(
            color: isSelected ? AppColors.infoSurface : AppColors.surface,
            borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
            border: Border.all(
              color: isSelected ? AppColors.navy : AppColors.border,
              width: isSelected ? 1.8 : 1,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(
                    icon,
                    size: 22,
                    color: isSelected ? AppColors.navy : AppColors.textSecondary,
                  ),
                  const Spacer(),
                  if (isSelected)
                    const Icon(Icons.check_circle, size: 18, color: AppColors.navy),
                ],
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(role.label, style: theme.textTheme.titleMedium),
              const SizedBox(height: 2),
              Text(
                role.description,
                style: theme.textTheme.bodySmall?.copyWith(height: 1.3),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
