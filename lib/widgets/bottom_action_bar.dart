import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import 'app_button.dart';

/// Bar putih di bawah layar berisi ringkasan dan tombol aksi.
class AppBottomActionBar extends StatelessWidget {
  const AppBottomActionBar({
    super.key,
    required this.caption,
    required this.value,
    required this.actionLabel,
    this.onPressed,
    this.isLoading = false,
  });

  final String caption;
  final String value;
  final String actionLabel;
  final VoidCallback? onPressed;
  final bool isLoading;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    final summary = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          caption,
          style: theme.textTheme.bodySmall,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        const SizedBox(height: 2),
        Text(
          value,
          style: theme.textTheme.titleLarge?.copyWith(fontSize: 18),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      ],
    );

    final actionButton = AppPrimaryButton(
      label: actionLabel,
      onPressed: onPressed,
      isLoading: isLoading,
    );

    return DecoratedBox(
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(top: BorderSide(color: AppColors.divider)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.lg - 4,
            AppSpacing.md - 4,
            AppSpacing.lg - 4,
            AppSpacing.md - 4,
          ),
          child: LayoutBuilder(
            builder: (context, constraints) {
              // Layar kecil: ringkasan dan tombol disusun vertikal.
              if (constraints.maxWidth < 420) {
                return Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    summary,
                    const SizedBox(height: AppSpacing.sm),
                    SizedBox(width: double.infinity, child: actionButton),
                  ],
                );
              }

              // Layar lebar: ringkasan dan tombol disusun horizontal.
              return Row(
                children: [
                  Expanded(child: summary),
                  const SizedBox(width: AppSpacing.md),
                  SizedBox(width: 190, child: actionButton),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}
