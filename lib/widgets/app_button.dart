import 'package:flutter/material.dart';

import '../theme/app_spacing.dart';

/// Tombol utama dengan status loading bawaan.
///
/// Saat [isLoading] aktif, tombol menampilkan spinner dan tidak bisa ditekan
/// dua kali, sehingga form tidak mengirim permintaan ganda.
class AppPrimaryButton extends StatelessWidget {
  const AppPrimaryButton({
    super.key,
    required this.label,
    this.onPressed,
    this.isLoading = false,
    this.icon,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool isLoading;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null && !isLoading;

    final Widget buttonContent = isLoading
        ? Row(
            mainAxisSize: MainAxisSize.min,
            children: const [
              SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                ),
              ),
              SizedBox(width: AppSpacing.sm),
              Text('Memproses...'),
            ],
          )
        : Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon != null) ...[
                Icon(icon, size: 20),
                const SizedBox(width: AppSpacing.sm),
              ],
              Text(label),
            ],
          );

    return FilledButton(
      onPressed: enabled ? onPressed : null,
      child: FittedBox(fit: BoxFit.scaleDown, child: buttonContent),
    );
  }
}
