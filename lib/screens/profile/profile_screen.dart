import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/user_role.dart';
import '../../providers/auth_provider.dart';
import '../../routes/app_routes.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_spacing.dart';
import '../../widgets/app_card.dart';
import '../../widgets/state_views.dart';

/// Profil akun yang sedang masuk.
///
/// Pengajar bisa melengkapi profil dari layar ini (T07). Upload KTM menyusul T08.
class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<AuthProvider>();
    final profile = provider.profile;
    final theme = Theme.of(context);

    if (profile == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Profil saya')),
        body: const EmptyStateView(
          title: 'Belum ada data profil',
          message: 'Masuk kembali untuk memuat data akun Anda.',
          icon: Icons.person_off_outlined,
        ),
      );
    }

    final isPengajar = profile.role == UserRole.pengajar;

    return Scaffold(
      appBar: AppBar(title: const Text('Profil saya')),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.md),
        children: [
          if (provider.noticeMessage != null) ...[
            InlineMessage(
              message: provider.noticeMessage!,
              kind: MessageKind.success,
              onDismiss: provider.clearMessages,
            ),
            const SizedBox(height: AppSpacing.md),
          ],
          AppCard(
            child: Column(
              children: [
                CircleAvatar(
                  radius: 34,
                  backgroundColor: AppColors.infoSurface,
                  child: Text(
                    profile.initials,
                    style: theme.textTheme.headlineSmall,
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                Text(
                  profile.fullName,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.titleLarge,
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(profile.email, style: theme.textTheme.bodySmall),
                const SizedBox(height: AppSpacing.md),
                Chip(label: Text(profile.role.label)),
                if (isPengajar) ...[
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    profile.isVerified
                        ? 'Pengajar sudah terverifikasi.'
                        : 'Status verifikasi: menunggu peninjauan admin.',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodySmall,
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          if (isPengajar)
            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text('Profil pengajar', style: theme.textTheme.titleMedium),
                      ),
                      TextButton.icon(
                        onPressed: () {
                          Navigator.of(context).pushNamed(AppRoutes.teacherProfileForm);
                        },
                        icon: const Icon(Icons.edit_outlined, size: 18),
                        label: Text(profile.hasTeacherProfile ? 'Edit' : 'Lengkapi'),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  if (!profile.hasTeacherProfile)
                    const InlineMessage(
                      message:
                          'Lengkapi bio, mata pelajaran, tarif, dan lokasi agar orang tua bisa menemukan Anda. Foto KTM menyusul di tahap T08.',
                    )
                  else ...[
                    _DetailRow(label: 'Bio', value: profile.bio ?? '-'),
                    const SizedBox(height: AppSpacing.sm),
                    _DetailRow(label: 'Mapel', value: profile.subjectsLabel),
                    const SizedBox(height: AppSpacing.sm),
                    _DetailRow(label: 'Tarif', value: profile.hourlyRateLabel),
                    const SizedBox(height: AppSpacing.sm),
                    _DetailRow(label: 'Lokasi', value: profile.locationName ?? '-'),
                  ],
                ],
              ),
            ),
          if (isPengajar) const SizedBox(height: AppSpacing.md),
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text('Detail akun', style: theme.textTheme.titleMedium),
                const SizedBox(height: AppSpacing.md),
                _DetailRow(label: 'Nama lengkap', value: profile.fullName),
                const SizedBox(height: AppSpacing.sm),
                _DetailRow(label: 'Email', value: profile.email),
                const SizedBox(height: AppSpacing.sm),
                _DetailRow(label: 'Peran', value: profile.role.label),
                if (profile.phone != null) ...[
                  const SizedBox(height: AppSpacing.sm),
                  _DetailRow(label: 'Telepon', value: profile.phone!),
                ],
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          OutlinedButton.icon(
            onPressed: provider.isBusy
                ? null
                : () async {
                    await provider.signOut();
                    if (context.mounted) {
                      Navigator.of(context).popUntil((route) => route.isFirst);
                    }
                  },
            icon: const Icon(Icons.logout),
            label: const Text('Keluar dari akun'),
          ),
        ],
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 110,
          child: Text(label, style: theme.textTheme.bodySmall),
        ),
        Expanded(
          child: Text(value, style: theme.textTheme.bodyMedium),
        ),
      ],
    );
  }
}
