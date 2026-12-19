import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/user_profile.dart';
import '../../models/user_role.dart';
import '../../providers/auth_provider.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_spacing.dart';
import '../../widgets/app_avatar.dart';
import '../../widgets/app_button.dart';
import '../../widgets/state_views.dart';
import 'admin_scaffold.dart';

enum _VerificationFilter { all, ready, missingKtm }

/// Panel admin untuk meninjau pengajar (T09).
///
/// Layar ini dipakai bila rute `AppRoutes.adminVerification` dibuka langsung;
/// konten intinya dibagikan dengan [AdminHomeScreen] lewat
/// [AdminVerificationBody].
class AdminVerificationScreen extends StatefulWidget {
  const AdminVerificationScreen({super.key});

  @override
  State<AdminVerificationScreen> createState() =>
      _AdminVerificationScreenState();
}

class _AdminVerificationScreenState extends State<AdminVerificationScreen> {
  final GlobalKey<AdminVerificationBodyState> _bodyKey =
      GlobalKey<AdminVerificationBodyState>();

  @override
  Widget build(BuildContext context) {
    final isBusy = context.watch<AuthProvider>().isBusy;

    return AdminScaffold(
      tab: AdminTab.beranda,
      title: 'Verifikasi',
      actions: [
        IconButton(
          onPressed: isBusy ? null : () => _bodyKey.currentState?.reload(),
          icon: const Icon(Icons.refresh_rounded),
          tooltip: 'Muat ulang',
        ),
      ],
      body: AdminVerificationBody(key: _bodyKey, showGreeting: false),
    );
  }
}

/// Konten utama verifikasi pengajar bergaya iOS dengan segmen filter,
/// daftar kartu terkelompok, dan animasi transisi yang halus.
class AdminVerificationBody extends StatefulWidget {
  const AdminVerificationBody({super.key, this.showGreeting = true});

  final bool showGreeting;

  @override
  State<AdminVerificationBody> createState() => AdminVerificationBodyState();
}

class AdminVerificationBodyState extends State<AdminVerificationBody> {
  late Future<List<UserProfile>> _future;
  String? _processingId;
  _VerificationFilter _filter = _VerificationFilter.all;

  @override
  void initState() {
    super.initState();
    _future = _load();
  }

  Future<List<UserProfile>> _load() {
    return context.read<AuthProvider>().fetchPendingTeachers();
  }

  Future<void> reload() async {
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
        await reload();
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

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<AuthProvider>();
    final profile = provider.profile;
    final isBusy = provider.isBusy || _processingId != null;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);

    if (profile?.role != UserRole.admin) {
      return const EmptyStateView(
        title: 'Khusus admin',
        message: 'Halaman ini hanya bisa dibuka oleh akun admin.',
        icon: Icons.lock_outline,
      );
    }

    return RefreshIndicator(
      color: AppColors.primary,
      backgroundColor: AppColors.surface,
      onRefresh: reload,
      child: FutureBuilder<List<UserProfile>>(
        future: _future,
        builder: (context, snapshot) {
          Widget child;
          if (snapshot.connectionState == ConnectionState.waiting) {
            child = ListView(
              key: const ValueKey('loading'),
              physics: const AlwaysScrollableScrollPhysics(),
              children: const [
                SizedBox(height: 120),
                LoadingView(message: 'Memuat daftar pengajar...'),
              ],
            );
          } else if (snapshot.hasError) {
            child = ListView(
              key: const ValueKey('error'),
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(AppSpacing.md),
              children: [
                if (widget.showGreeting)
                  _IosHeader(
                    profile: profile!,
                    pendingCount: null,
                    isConfigured: provider.isConfigured,
                    setupHint: provider.setupHint,
                  ),
                const SizedBox(height: 48),
                ErrorStateView(
                  message: snapshot.error.toString(),
                  onRetry: reload,
                ),
              ],
            );
          } else {
            final allItems = snapshot.data ?? const <UserProfile>[];
            final readyCount = allItems.where(_hasKtm).length;
            final missingCount = allItems.length - readyCount;
            final filteredItems = switch (_filter) {
              _VerificationFilter.all => allItems,
              _VerificationFilter.ready => allItems.where(_hasKtm).toList(),
              _VerificationFilter.missingKtm =>
                allItems.where((t) => !_hasKtm(t)).toList(),
            };

            child = ListView(
              key: ValueKey('loaded_${_filter.name}_${allItems.length}'),
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.md,
                AppSpacing.xs,
                AppSpacing.md,
                AppSpacing.xl,
              ),
              children: [
                if (widget.showGreeting)
                  _IosHeader(
                    profile: profile!,
                    pendingCount: allItems.length,
                    isConfigured: provider.isConfigured,
                    setupHint: provider.setupHint,
                  )
                else
                  Padding(
                    padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                    child: Semantics(
                      header: true,
                      child: Text(
                        '${allItems.length} pengajar menunggu keputusan',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ),
                  ),
                if (allItems.isNotEmpty) ...[
                  _IosSegmentedFilter(
                    selected: _filter,
                    totalCount: allItems.length,
                    readyCount: readyCount,
                    missingCount: missingCount,
                    onChanged: (next) => setState(() => _filter = next),
                  ),
                  const SizedBox(height: AppSpacing.md),
                ],
                if (allItems.isEmpty)
                  const Padding(
                    padding: EdgeInsets.only(top: 40),
                    child: EmptyStateView(
                      title: 'Belum ada pengajar menunggu verifikasi',
                      message: 'Pengajuan baru akan muncul di sini.',
                      icon: Icons.verified_user_outlined,
                    ),
                  )
                else if (filteredItems.isEmpty)
                  const Padding(
                    padding: EdgeInsets.only(top: 40),
                    child: EmptyStateView(
                      title: 'Tidak ada pengajar di kategori ini',
                      message: 'Pilih kategori lain di atas untuk melihat pengajuan.',
                      icon: Icons.filter_list_off_outlined,
                    ),
                  )
                else
                  for (var i = 0; i < filteredItems.length; i++)
                    Padding(
                      padding: const EdgeInsets.only(bottom: AppSpacing.md),
                      child: _AnimatedCardEntrance(
                        index: i,
                        reduceMotion: reduceMotion,
                        child: _TeacherCard(
                          teacher: filteredItems[i],
                          isProcessing: _processingId == filteredItems[i].id,
                          isEnabled: !isBusy,
                          onReject: () => _setVerified(filteredItems[i], false),
                          onApprove: () => _setVerified(filteredItems[i], true),
                        ),
                      ),
                    ),
              ],
            );
          }

          return AnimatedSwitcher(
            duration: reduceMotion
                ? Duration.zero
                : const Duration(milliseconds: 240),
            switchInCurve: Curves.easeOutCubic,
            switchOutCurve: Curves.easeOutCubic,
            child: child,
          );
        },
      ),
    );
  }
}

class _IosHeader extends StatelessWidget {
  const _IosHeader({
    required this.profile,
    required this.pendingCount,
    required this.isConfigured,
    required this.setupHint,
  });

  final UserProfile profile;
  final int? pendingCount;
  final bool isConfigured;
  final String setupHint;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final count = pendingCount ?? 0;

    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Halo, ${profile.firstName}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: AppColors.textSecondary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: AppColors.infoSurface,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: const Text(
                  'Admin',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: AppColors.primaryDark,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Semantics(
            header: true,
            child: Text(
              'Verifikasi Pengajar',
              style: theme.textTheme.headlineSmall?.copyWith(
                fontSize: 26,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.4,
                color: AppColors.deepNavy,
              ),
            ),
          ),
          if (pendingCount != null) ...[
            const SizedBox(height: 6),
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: count > 0
                        ? AppColors.warningSurface
                        : AppColors.successSurface,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        count > 0
                            ? Icons.hourglass_top_rounded
                            : Icons.check_circle_outline_rounded,
                        size: 14,
                        color: count > 0
                            ? AppColors.warning
                            : AppColors.success,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        count > 0
                            ? '$count pengajar menunggu keputusan'
                            : 'Semua pengajuan sudah ditinjau',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: count > 0
                              ? AppColors.warning
                              : AppColors.success,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ],
          if (!isConfigured) ...[
            const SizedBox(height: AppSpacing.md),
            InlineMessage(message: setupHint, kind: MessageKind.info),
          ],
        ],
      ),
    );
  }
}

class _IosSegmentedFilter extends StatelessWidget {
  const _IosSegmentedFilter({
    required this.selected,
    required this.totalCount,
    required this.readyCount,
    required this.missingCount,
    required this.onChanged,
  });

  final _VerificationFilter selected;
  final int totalCount;
  final int readyCount;
  final int missingCount;
  final ValueChanged<_VerificationFilter> onChanged;

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final segments = [
      (_VerificationFilter.all, 'Semua ($totalCount)'),
      (_VerificationFilter.ready, 'Siap ($readyCount)'),
      (_VerificationFilter.missingKtm, 'Belum KTM ($missingCount)'),
    ];
    final selectedIndex = segments.indexWhere((s) => s.$1 == selected);

    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: AppColors.infoSurface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.cardBorder),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final segmentWidth = constraints.maxWidth / segments.length;
          return Stack(
            children: [
              AnimatedPositioned(
                duration: reduceMotion
                    ? Duration.zero
                    : const Duration(milliseconds: 220),
                curve: Curves.easeOutCubic,
                left: selectedIndex * segmentWidth,
                top: 0,
                bottom: 0,
                width: segmentWidth,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(10),
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.deepNavy.withValues(alpha: 0.08),
                        blurRadius: 8,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                ),
              ),
              Row(
                children: [
                  for (final seg in segments)
                    Expanded(
                      child: Semantics(
                        button: true,
                        selected: seg.$1 == selected,
                        label: seg.$2,
                        child: GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: () => onChanged(seg.$1),
                          child: Container(
                            constraints: const BoxConstraints(minHeight: 44),
                            alignment: Alignment.center,
                            padding: const EdgeInsets.symmetric(horizontal: 6),
                            child: Text(
                              seg.$2,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: seg.$1 == selected
                                    ? FontWeight.w700
                                    : FontWeight.w500,
                                color: seg.$1 == selected
                                    ? AppColors.deepNavy
                                    : AppColors.textSecondary,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ],
          );
        },
      ),
    );
  }
}

class _AnimatedCardEntrance extends StatelessWidget {
  const _AnimatedCardEntrance({
    required this.index,
    required this.reduceMotion,
    required this.child,
  });

  final int index;
  final bool reduceMotion;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (reduceMotion) return child;
    final delayFactor = (index.clamp(0, 5) * 0.08);
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0, end: 1),
      duration: Duration(milliseconds: 260 + (index.clamp(0, 5) * 45)),
      curve: Curves.easeOutCubic,
      builder: (context, value, inner) {
        final adjusted = ((value - delayFactor) / (1 - delayFactor)).clamp(
          0.0,
          1.0,
        );
        return Opacity(
          opacity: adjusted,
          child: Transform.translate(
            offset: Offset(0, 14 * (1 - adjusted)),
            child: inner,
          ),
        );
      },
      child: child,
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

    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.cardBorder),
        boxShadow: [
          BoxShadow(
            color: AppColors.deepNavy.withValues(alpha: 0.05),
            blurRadius: 18,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                AppAvatar(name: teacher.fullName, size: 46),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        teacher.fullName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.titleMedium?.copyWith(
                          color: AppColors.deepNavy,
                        ),
                      ),
                      const SizedBox(height: 2),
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
                message:
                    'Pengajar ini belum mengunggah foto KTM. Minta pengajar mengunggahnya dulu sebelum disetujui.',
                kind: MessageKind.info,
              ),
            const SizedBox(height: AppSpacing.md),
            Container(
              decoration: BoxDecoration(
                color: AppColors.softWhite,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.cardBorder),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 10,
                    ),
                    child: _DetailLine(
                      icon: Icons.menu_book_outlined,
                      text: teacher.subjectsLabel,
                    ),
                  ),
                  const Divider(height: 1),
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 10,
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: _DetailLine(
                            icon: Icons.payments_outlined,
                            text: rate,
                          ),
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        Expanded(
                          child: _DetailLine(
                            icon: Icons.place_outlined,
                            text: teacher.locationName ?? '-',
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (bio != null) ...[
                    const Divider(height: 1),
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                      child: Text(
                        bio,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodySmall?.copyWith(height: 1.45),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            Row(
              children: [
                SizedBox(
                  width: 108,
                  child: _PressScale(
                    enabled: isEnabled,
                    child: OutlinedButton(
                      style: _rejectStyle(context),
                      onPressed: isEnabled ? onReject : null,
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.close_rounded, size: 18),
                          SizedBox(width: 4),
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
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: _PressScale(
                    enabled: isEnabled && hasKtm,
                    child: AppPrimaryButton(
                      label: 'Setujui',
                      icon: Icons.check_rounded,
                      isLoading: isProcessing,
                      onPressed: isEnabled && hasKtm ? onApprove : null,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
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

class _PressScale extends StatefulWidget {
  const _PressScale({required this.enabled, required this.child});

  final bool enabled;
  final Widget child;

  @override
  State<_PressScale> createState() => _PressScaleState();
}

class _PressScaleState extends State<_PressScale> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    return Listener(
      onPointerDown: widget.enabled
          ? (_) => setState(() => _pressed = true)
          : null,
      onPointerUp: (_) {
        if (_pressed) setState(() => _pressed = false);
      },
      onPointerCancel: (_) {
        if (_pressed) setState(() => _pressed = false);
      },
      child: AnimatedScale(
        scale: _pressed && widget.enabled && !reduceMotion ? 0.97 : 1.0,
        duration: reduceMotion
            ? Duration.zero
            : const Duration(milliseconds: 110),
        curve: Curves.easeOutCubic,
        child: widget.child,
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
        Icon(icon, size: 17, color: AppColors.primary),
        const SizedBox(width: AppSpacing.sm),
        Flexible(
          child: Text(
            text,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.bodyMedium,
          ),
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
      height: 116,
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: AppColors.infoSurface,
        borderRadius: BorderRadius.circular(14),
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
                const Text(
                  'Foto KTM',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: AppColors.primaryDark,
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
                      backgroundColor: AppColors.surface,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      minimumSize: const Size(0, 36),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(999),
                      ),
                    ),
                    onPressed: () => _openViewer(context),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text('Lihat'),
                        SizedBox(width: 2),
                        Icon(Icons.chevron_right_rounded, size: 18),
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

  /// Membuka foto dalam dialog animasi iOS yang bisa dicubit untuk diperbesar.
  void _openViewer(BuildContext context) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    showGeneralDialog<void>(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'Tutup pratinjau KTM',
      transitionDuration: reduceMotion
          ? Duration.zero
          : const Duration(milliseconds: 240),
      pageBuilder: (dialogContext, _, _) => Dialog(
        insetPadding: const EdgeInsets.all(AppSpacing.md),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.md,
            AppSpacing.sm,
            8,
            AppSpacing.md,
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
                    icon: const Icon(Icons.close_rounded),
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
      transitionBuilder: (context, anim, _, child) {
        if (reduceMotion) return child;
        final curved = CurvedAnimation(parent: anim, curve: Curves.easeOutCubic);
        return FadeTransition(
          opacity: curved,
          child: ScaleTransition(
            scale: Tween<double>(begin: 0.94, end: 1.0).animate(curved),
            child: child,
          ),
        );
      },
    );
  }
}

class _KtmThumbnail extends StatelessWidget {
  const _KtmThumbnail({required this.url});

  final String url;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(10),
      child: ColoredBox(
        color: AppColors.surface,
        child: SizedBox(
          width: 124,
          height: 92,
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
