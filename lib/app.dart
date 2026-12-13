import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'providers/auth_provider.dart';
import 'repositories/auth_repository.dart';
import 'routes/app_router.dart';
import 'screens/auth/auth_gate.dart';
import 'services/app_config.dart';
import 'theme/app_theme.dart';

/// Aplikasi Luminusa.
///
/// Menyediakan [AuthProvider] ke seluruh layar dan memasang rute serta tema.
class LuminusaApp extends StatelessWidget {
  const LuminusaApp({super.key, required this.config});

  final AppConfig config;

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider<AuthProvider>(
      create: (_) => AuthProvider(
        repository: AuthRepository(),
        config: config,
      )..restoreSession(),
      child: MaterialApp(
        title: 'Luminusa',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light,
        onGenerateRoute: AppRouter.onGenerateRoute,
        home: const AuthGate(),
      ),
    );
  }
}
