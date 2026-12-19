import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/user_profile.dart';
import '../../models/user_role.dart';
import '../../providers/auth_provider.dart';
import '../../routes/app_routes.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_spacing.dart';
import '../../widgets/app_avatar.dart';
import '../../widgets/app_button.dart';
import '../../widgets/app_card.dart';
import '../../widgets/state_views.dart';
import 'admin_capsule_navigation_bar.dart';

/// Panel admin untuk meninjau pengajar (T09).
class AdminVerificationScreen extends StatefulWidget {
  const AdminVerificationScreen({super.key});

  @override
  State<AdminVerificationScreen> createState() =>
      _AdminVerificationScreenState();
}

class _AdminVerificationScreenState extends State<AdminVerificationScreen> {
  late Future<List<UserProfile>> _future;

  /// ID pengajar yang keputusannya sedang dikirim. Hanya kartu ini yang
  /// menampilkan spinner; tombol kartu lain dinonaktifkan sementara.
  String? _processingId;

  @override
  void initState() {
    super.initState();
    _future = _load();
  }

  Future<List<UserProfile>> _load() {
    return context.read<AuthProvider>().fetchPendingTeachers();
  }

  Future<void> _reload() async {
    setState(() {
      _future = _load();
    });
    await _future;
  }

  Future<void> _setVerified(UserProfile teacher, bool verified) async {
    final provider = context.read<AuthProvider>();
    setState(() => _processingId = teacher.id);
    try {
      final ok = await provider.verifyTeacher(
        userId: teacher.id,
        verified: verified,
      );
      if (!mounted) return;
      if (ok) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(
              content: Text(
                verified
                    ? '${teacher.fullName} disetujui.'
                    : 'Status ${teacher.fullName} diubah menjadi belum terverifikasi.',
              ),
            ),
          );
        await _reload();
      } else {
        final msg = provider.errorMessage ?? 'Gagal memperbarui status.';
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(SnackBar(content: Text(msg)));
      }
    } finally {
      if (mounted) setState(() => _processingId = null);
    }
  }

  void _onTabSelected(int index) {
    if (index == 1) return;
    if (index == 0) {
      Navigator.of(context).maybePop();
      return;
    }
    Navigator.of(context).pushNamed(AppRoutes.profile);
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<AuthProvider>();
    final profile = provider.profile;
    final isBusy = provider.isBusy || _processingId != null;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Verifikasi pengajar'),
        actions: [
          IconButton(
            onPressed: provider.isBusy ? null : _reload,
            icon: const Icon(Icons.refresh),
            tooltip: 'Muat ulang',
          ),
        ],
      ),
      bottomNavigationBar: AdminCapsuleNavigationBar(
        selectedIndex: 1,
        onDestinationSelected: _onTabSelected,
      ),
      body: profile?.role != UserRole.admin
          ? const EmptyStateView(
              title: 'Khusus admin',
              message: 'Halaman ini hanya bisa dibuka oleh akun admin.',
              icon: Icons.lock_outline,
            )
          : RefreshIndicator(
              onRefresh: _reload,
              child: FutureBuilder<List<UserProfile>>(
                future: _future,
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const LoadingView(
                      message: 'Memuat daftar pengajar...',
                    );
                  }
                  if (snapshot.hasError) {
                    return ListView(
                      children: [
                        const SizedBox(height: 80),
                        ErrorStateView(
                          message: snapshot.error.toString(),
                          onRetry: _reload,
                        ),
                      ],
                    );
                  }
                  final items = snapshot.data ?? const <UserProfile>[];
                  if (items.isEmpty) {
                    return ListView(
                      children: const [
                        SizedBox(height: 80),
                        EmptyStateView(
                          title: 'Belum ada pengajar menunggu verifikasi',
                          message: 'Pengajuan baru akan muncul di sini.',
                          icon: Icons.verified_user_outlined,
                        ),
                      ],
                    );
                  }

                  return ListView.builder(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.md,
                      AppSpacing.xs,
                      AppSpacing.md,
                      AppSpacing.md,
                    ),
                    itemCount: items.length + 1,
                    itemBuilder: (context, index) {
                      if (index == 0) {
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: Semantics(
                            header: true,
                            child: Text(
                              '${items.length} pengajar menunggu keputusan',
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                          ),
                        );
                      }

                      final teacher = items[index - 1];
                      return Padding(
                        padding: const EdgeInsets.only(bottom: AppSpacing.md),
                        child: _TeacherCard(
                          teacher: teacher,
                          isProcessing: _processingId == teacher.id,
                          isEnabled: !isBusy,
                          onReject: () => _setVerified(teacher, false),
                          onApprove: () => _setVerified(teacher, true),
                        ),
                      );
                    },
                  );
                },
              ),
            ),
    );
  }
}

/// Foto KTM dianggap ada bila alamatnya terisi (bukan spasi kosong).
bool _hasKtm(UserProfile teacher) =>
    teacher.ktmUrl != null && teacher.ktmUrl!.trim().isNotEmpty;

class _TeacherCard extends StatelessWidget {
  const _TeacherCard({
    required this.teacher,
    required this.isProcessing,
    required this.isEnabled,
    required this.onReject,
    required this.onApprove,
  });

  final UserProfile teacher;
  final bool isProcessing;
  final bool isEnabled;
  final VoidCallback onReject;
  final VoidCallback onApprove;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final bio = teacher.bio;
    final hasKtm = _hasKtm(teacher);
    final rate = teacher.hourlyRate == null
        ? '-'
        : '${teacher.hourlyRateLabel} per jam';

    return AppCard(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              AppAvatar(name: teacher.fullName, size: 44),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      teacher.fullName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleMedium,
                    ),
                    Text(
                      teacher.email,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              const _StatusChip(label: 'Menunggu'),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          if (hasKtm)
            _KtmPreview(url: teacher.ktmUrl!, teacherName: teacher.fullName)
          else
            const InlineMessage(
              message: 'Pengajar ini belum mengunggah foto KTM. Minta pengajar mengunggahnya dulu sebelum disetujui.',
              kind: MessageKind.info,
            ),
          const SizedBox(height: AppSpacing.md),
          _DetailLine(
            icon: Icons.menu_book_outlined,
            text: teacher.subjectsLabel,
          ),
          const SizedBox(height: AppSpacing.sm),
          Row(
            children: [
              Flexible(
                child: _DetailLine(icon: Icons.payments_outlined, text: rate),
              ),
              const SizedBox(width: AppSpacing.sm),
              Flexible(
                child: _DetailLine(
                  icon: Icons.place_outlined,
                  text: teacher.locationName ?? '-',
                ),
              ),
            ],
          ),
          if (bio != null)
            Padding(
              padding: const EdgeInsets.only(top: AppSpacing.sm),
              child: Text(
                bio,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodySmall?.copyWith(height: 1.45),
              ),
            ),
          const SizedBox(height: AppSpacing.md),
          Row(
            children: [
              SizedBox(
                width: 104,
                child: OutlinedButton(
                  style: _rejectStyle(context),
                  onPressed: isEnabled ? onReject : null,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.close, size: 20),
                      const SizedBox(width: 4),
                      Flexible(
                        child: Text(
                          'Tolak',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          softWrap: false,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: AppPrimaryButton(
                  label: 'Setujui',
                  icon: Icons.check,
                  isLoading: isProcessing,
                  onPressed: isEnabled && hasKtm ? onApprove : null,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  /// Gaya tombol Tolak: putih, garis merah bahaya, teks merah bahaya.
  ButtonStyle? _rejectStyle(BuildContext context) {
    final base = Theme.of(context).outlinedButtonTheme.style;

    return base?.copyWith(
      foregroundColor: WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.disabled)
            ? AppColors.textSecondary
            : AppColors.danger,
      ),
      backgroundColor: const WidgetStatePropertyAll(Colors.white),
      padding: const WidgetStatePropertyAll(
        EdgeInsets.symmetric(horizontal: AppSpacing.sm),
      ),
      side: WidgetStateProperty.resolveWith(
        (states) => BorderSide(
          color: states.contains(WidgetState.disabled)
              ? AppColors.border
              : AppColors.danger,
          width: 1.5,
        ),
      ),
    );
  }
}

class _StatusChip extends StatelessWidget {
  const _StatusChip({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Status $label',
      excludeSemantics: true,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          color: AppColors.warningSurface,
          borderRadius: BorderRadius.circular(999),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 6,
              height: 6,
              decoration: const BoxDecoration(
                color: AppColors.warning,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 6),
            Text(
              label,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: AppColors.warning,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DetailLine extends StatelessWidget {
  const _DetailLine({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 18, color: AppColors.textSecondary),
        const SizedBox(width: AppSpacing.sm),
        Flexible(
          child: Text(text, style: Theme.of(context).textTheme.bodyMedium),
        ),
      ],
    );
  }
}

/// Pratinjau kecil foto KTM dengan tombol untuk melihat lebih besar.
class _KtmPreview extends StatelessWidget {
  const _KtmPreview({required this.url, required this.teacherName});

  final String url;
  final String teacherName;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 120,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.infoSurface,
        borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
        border: Border.all(color: AppColors.cardBorder),
      ),
      child: Row(
        children: [
          _KtmThumbnail(url: url),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Foto KTM',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textSecondary,
                  ),
                ),
                Semantics(
                  label: 'Lihat foto KTM, $teacherName',
                  button: true,
                  onTap: () => _openViewer(context),
                  excludeSemantics: true,
                  child: TextButton(
                    style: TextButton.styleFrom(
                      alignment: Alignment.centerLeft,
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                    ),
                    onPressed: () => _openViewer(context),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text('Lihat'),
                        Icon(Icons.chevron_right, size: 18),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// Membuka foto dalam dialog yang bisa dicubit untuk diperbesar.
  void _openViewer(BuildContext context) {
    showDialog<void>(
      context: context,
      builder: (dialogContext) => Dialog(
        insetPadding: const EdgeInsets.all(AppSpacing.md),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.md,
            AppSpacing.sm,
            8,
            8,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Foto KTM, $teacherName',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                  ),
                  IconButton(
                    tooltip: 'Tutup',
                    onPressed: () => Navigator.of(dialogContext).pop(),
                    icon: const Icon(Icons.close),
                  ),
                ],
              ),
              Flexible(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
                  child: InteractiveViewer(
                    maxScale: 4,
                    child: Semantics(
                      label: 'Foto KTM, $teacherName',
                      image: true,
                      child: Image.network(
                        url,
                        fit: BoxFit.contain,
                        errorBuilder: (context, error, stackTrace) =>
                            const _KtmErrorBox(),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _KtmThumbnail extends StatelessWidget {
  const _KtmThumbnail({required this.url});

  final String url;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(AppSpacing.sm),
      child: SizedBox(
        width: 128,
        height: 96,
        child: Image.network(
          url,
          fit: BoxFit.contain,
          loadingBuilder: (context, child, progress) {
            if (progress == null) return child;
            return const Center(
              child: SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
            );
          },
          errorBuilder: (context, error, stackTrace) =>
              const _KtmErrorBox(compact: true),
        ),
      ),
    );
  }
}

class _KtmErrorBox extends StatelessWidget {
  const _KtmErrorBox({this.compact = false});

  final bool compact;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.sm),
      color: AppColors.surface,
      alignment: Alignment.center,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.broken_image_outlined,
            size: compact ? 20 : 32,
            color: AppColors.textSecondary,
          ),
          const SizedBox(height: 4),
          Flexible(
            child: Text(
              'Foto KTM tidak bisa dimuat.',
              textAlign: TextAlign.center,
              overflow: TextOverflow.ellipsis,
              maxLines: compact ? 2 : 4,
              style: TextStyle(
                fontSize: compact ? 11 : 13,
                color: AppColors.textSecondary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
