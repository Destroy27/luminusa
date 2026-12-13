import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../providers/auth_provider.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_spacing.dart';
import '../home/home_screen.dart';
import 'login_screen.dart';

/// Gerbang utama: memilih layar sesuai status sesi.
///
/// Selama sesi tersimpan diperiksa, pengguna melihat splash singkat. Setelah
/// itu Login atau Home ditampilkan otomatis (tanpa navigasi manual).
class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    final status = context.watch<AuthProvider>().status;

    return switch (status) {
      AuthStatus.checking => const _SplashScreen(),
      AuthStatus.signedIn => const HomeScreen(),
      AuthStatus.signedOut => const LoginScreen(),
    };
  }
}

class _SplashScreen extends StatelessWidget {
  const _SplashScreen();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                color: AppColors.navy,
                borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
              ),
              child: const Icon(
                Icons.auto_stories_outlined,
                color: Colors.white,
                size: 36,
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            Text('Luminusa', style: theme.textTheme.headlineSmall),
            const SizedBox(height: AppSpacing.lg),
            const SizedBox(
              width: 24,
              height: 24,
              child: CircularProgressIndicator(strokeWidth: 2.5),
            ),
          ],
        ),
      ),
    );
  }
}
