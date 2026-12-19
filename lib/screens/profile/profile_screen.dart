import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../admin/admin_scaffold.dart';
import '../../models/user_role.dart';
import '../../providers/auth_provider.dart';
import '../../routes/app_routes.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_spacing.dart';
import '../../widgets/app_card.dart';
import '../../widgets/state_views.dart';

/// Profil akun yang sedang masuk.
///
/// Pengajar bisa melengkapi profil (T07) dan upload KTM (T08).
class ProfileScreen extends StatelessWidget {
  /// `true` saat profil dibuka sebagai tab dari navigasi kapsul admin.
  /// Kapsul bawah tetap tampil dan tombol kembali disembunyikan.
  const ProfileScreen({
    super.key,
    this.asAdminTab = false,
    this.asTeacherTab = false,
    this.showAppBar = true,
  });

  final bool asAdminTab;
  final bool asTeacherTab;
  final bool showAppBar;

  Widget _shell(BuildContext context, Widget body) {
    if (asTeacherTab) {
      return Scaffold(appBar: null, body: body);
    }
    if (asAdminTab) {
      return AdminScaffold(
        tab: AdminTab.profil,
        title: 'Profil saya',
        automaticallyImplyLeading: false,
        body: body,
      );
    }
    return Scaffold(
      appBar: showAppBar ? AppBar(title: const Text('Profil saya')) : null,
      body: body,
    );
  }

  Future<void> _pickAndUpload(BuildContext context, ImageSource source) async {
    final provider = context.read<AuthProvider>();
    final picker = ImagePicker();
    final file = await picker.pickImage(
      source: source,
      imageQuality: 85,
      maxWidth: 1600,
    );
    if (file == null || !context.mounted) return;
    final ok = await provider.uploadKtm(file);
    if (!context.mounted || !ok) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        const SnackBar(content: Text('Foto KTM berhasil diunggah.')),
      );
  }

  void _showUploadSheet(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (sheetContext) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: const Icon(Icons.photo_camera_outlined),
                title: const Text('Ambil foto dari kamera'),
                onTap: () {
                  Navigator.of(sheetContext).pop();
                  _pickAndUpload(context, ImageSource.camera);
                },
              ),
              ListTile(
                leading: const Icon(Icons.photo_library_outlined),
                title: const Text('Pilih dari galeri'),
                onTap: () {
                  Navigator.of(sheetContext).pop();
                  _pickAndUpload(context, ImageSource.gallery);
                },
              ),
              const SizedBox(height: AppSpacing.sm),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<AuthProvider>();
    final profile = provider.profile;
    final theme = Theme.of(context);

    if (profile == null) {
      return _shell(
        context,
        const EmptyStateView(
          title: 'Belum ada data profil',
          message: 'Masuk kembali untuk memuat data akun Anda.',
          icon: Icons.person_off_outlined,
        ),
      );
    }

    final isPengajar = profile.role == UserRole.pengajar;

    return _shell(
      context,
      ListView(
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
          if (provider.errorMessage != null) ...[
            InlineMessage(
              message: provider.errorMessage!,
              kind: MessageKind.error,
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
                        ? 'Status verifikasi: disetujui admin.'
                        : (profile.ktmUrl == null
                              ? 'Status verifikasi: belum unggah KTM.'
                              : 'Status verifikasi: menunggu peninjauan admin.'),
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
                        child: Text(
                          'Profil pengajar',
                          style: theme.textTheme.titleMedium,
                        ),
                      ),
                      TextButton.icon(
                        onPressed: provider.isBusy
                            ? null
                            : () {
                                Navigator.of(context)
                                    .pushNamed(AppRoutes.teacherProfileForm);
                              },
                        icon: const Icon(Icons.edit_outlined, size: 18),
                        label: Text(
                          profile.hasTeacherProfile ? 'Edit' : 'Lengkapi',
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  if (!profile.hasTeacherProfile)
                    const InlineMessage(
                      message: 'Lengkapi bio, mata pelajaran, tarif, dan lokasi agar orang tua bisa menemukan Anda.',
                    )
                  else ...[
                    _DetailRow(label: 'Bio', value: profile.bio ?? '-'),
                    const SizedBox(height: AppSpacing.sm),
                    _DetailRow(label: 'Mapel', value: profile.subjectsLabel),
                    const SizedBox(height: AppSpacing.sm),
                    _DetailRow(label: 'Tarif', value: profile.hourlyRateLabel),
                    const SizedBox(height: AppSpacing.sm),
                    _DetailRow(
                      label: 'Lokasi',
                      value: profile.locationName ?? '-',
                    ),
                  ],
                ],
              ),
            ),
          if (isPengajar) const SizedBox(height: AppSpacing.md),
          if (isPengajar)
            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text('Verifikasi KTM', style: theme.textTheme.titleMedium),
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    'Unggah foto KTM yang jelas. Admin akan meninjau sebelum profil Anda tampil sebagai pengajar terverifikasi.',
                    style: theme.textTheme.bodySmall,
                  ),
                  const SizedBox(height: AppSpacing.md),
                  if (profile.ktmUrl != null)
                    ClipRRect(
                      borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
                      child: Image.network(
                        profile.ktmUrl!,
                        height: 180,
                        width: double.infinity,
                        fit: BoxFit.cover,
                        errorBuilder: (context, error, stackTrace) {
                          return Container(
                            height: 120,
                            alignment: Alignment.center,
                            color: AppColors.infoSurface,
                            child: const Text(
                              'Foto KTM tersimpan (pratinjau tidak tersedia).',
                            ),
                          );
                        },
                        loadingBuilder: (context, child, progress) {
                          if (progress == null) return child;
                          return Container(
                            height: 180,
                            alignment: Alignment.center,
                            color: AppColors.infoSurface,
                            child: const CircularProgressIndicator(),
                          );
                        },
                      ),
                    )
                  else
                    Container(
                      height: 120,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: AppColors.infoSurface,
                        borderRadius: BorderRadius.circular(
                          AppSpacing.radiusMd,
                        ),
                      ),
                      child: const Text('Belum ada foto KTM.'),
                    ),
                  const SizedBox(height: AppSpacing.md),
                  FilledButton.icon(
                    onPressed: provider.isBusy
                        ? null
                        : () => _showUploadSheet(context),
                    icon: provider.isBusy
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.upload_outlined),
                    label: Text(
                      profile.ktmUrl == null
                          ? 'Unggah foto KTM'
                          : 'Ganti foto KTM',
                    ),
                  ),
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
        Expanded(child: Text(value, style: theme.textTheme.bodyMedium)),
      ],
    );
  }
}
