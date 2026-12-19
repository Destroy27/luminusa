import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../providers/auth_provider.dart';
import '../../widgets/state_views.dart';
import 'admin_scaffold.dart';
import 'admin_verification_screen.dart';

/// Beranda admin: langsung menampilkan panel verifikasi pengajar bergaya iOS
/// tanpa perantara menu, dengan navigasi kapsul tiga tab (Beranda, Pengguna, Profil).
class AdminHomeScreen extends StatefulWidget {
  const AdminHomeScreen({super.key});

  @override
  State<AdminHomeScreen> createState() => _AdminHomeScreenState();
}

class _AdminHomeScreenState extends State<AdminHomeScreen> {
  final GlobalKey<AdminVerificationBodyState> _verificationKey =
      GlobalKey<AdminVerificationBodyState>();

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<AuthProvider>();
    final profile = provider.profile;

    if (profile == null) {
      return const Scaffold(
        body: LoadingView(message: 'Menyiapkan beranda...'),
      );
    }

    return AdminScaffold(
      tab: AdminTab.beranda,
      title: 'Luminusa',
      actions: [
        IconButton(
          onPressed: provider.isBusy
              ? null
              : () => _verificationKey.currentState?.reload(),
          icon: const Icon(Icons.refresh_rounded),
          tooltip: 'Muat ulang',
        ),
      ],
      body: AdminVerificationBody(key: _verificationKey),
    );
  }
}
