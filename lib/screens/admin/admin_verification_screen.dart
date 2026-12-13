import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/user_role.dart';
import '../../providers/auth_provider.dart';
import '../../widgets/state_views.dart';

/// Panel admin untuk meninjau pengajar baru.
///
/// Daftar pengajar menunggu verifikasi, tombol setujui/tolak, dan unggahan KTM
/// dikerjakan pada T09. Layar ini sudah ada agar rute dan akses peran siap.
class AdminVerificationScreen extends StatelessWidget {
  const AdminVerificationScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final profile = context.watch<AuthProvider>().profile;

    return Scaffold(
      appBar: AppBar(title: const Text('Verifikasi pengajar')),
      body: profile?.role != UserRole.admin
          ? const EmptyStateView(
              title: 'Khusus admin',
              message: 'Halaman ini hanya bisa dibuka oleh akun admin.',
              icon: Icons.lock_outline,
            )
          : const EmptyStateView(
              title: 'Belum ada pengajar menunggu verifikasi',
              message: 'Daftar pengajuan dan tombol setujui/tolak tersedia pada '
                  'tahap T09.',
              icon: Icons.verified_user_outlined,
            ),
    );
  }
}
