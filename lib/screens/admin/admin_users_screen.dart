import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/account_status.dart';
import '../../models/admin_user_summary.dart';
import '../../models/user_role.dart';
import '../../providers/admin_user_provider.dart';
import '../../providers/auth_provider.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_spacing.dart';
import '../../widgets/app_avatar.dart';
import '../../widgets/app_card.dart';
import '../../widgets/state_views.dart';
import 'admin_scaffold.dart';
import 'admin_widgets.dart';

/// Layar Pengguna admin: daftar semua pengguna, performa, status akun, dan
/// aksi Suspend serta Blacklist (T09).
class AdminUsersScreen extends StatefulWidget {
  const AdminUsersScreen({super.key});

  @override
  State<AdminUsersScreen> createState() => _AdminUsersScreenState();
}

class _AdminUsersScreenState extends State<AdminUsersScreen> {
  /// Filter status akun; `null` berarti semua pengguna.
  AccountStatus? _filter;

  @override
  void initState() {
    super.initState();
    final provider = context.read<AdminUserProvider>();
    if (provider.status == UsersLoadStatus.idle) {
      // Ditunda agar notifikasi tidak terjadi di tengah build pertama.
      unawaited(Future<void>.microtask(provider.loadUsers));
    }
  }

  Future<void> _changeStatus(
    AdminUserSummary user,
    AccountStatus target,
  ) async {
    final confirmed = await showDialog<String>(
      context: context,
      builder: (dialogContext) =>
          _StatusConfirmDialog(user: user, target: target),
    );
    if (confirmed == null || !mounted) return;

    final provider = context.read<AdminUserProvider>();
    final ok = await provider.setAccountStatus(
      userId: user.id,
      status: target,
      reason: confirmed,
    );
    if (!mounted) return;

    final message = ok ? provider.noticeMessage : provider.errorMessage;
    if (message == null) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
    provider.clearMessages();
  }

  @override
  Widget build(BuildContext context) {
    final isAdmin =
        context.watch<AuthProvider>().profile?.role == UserRole.admin;

    return AdminScaffold(
      tab: AdminTab.pengguna,
      title: 'Pengguna',
      automaticallyImplyLeading: false,
      actions: [
        IconButton(
          tooltip: 'Muat ulang',
          onPressed: isAdmin ? _reload : null,
          icon: const Icon(Icons.refresh),
        ),
      ],
      body: !isAdmin
          ? const EmptyStateView(
              title: 'Khusus admin',
              message: 'Halaman ini hanya bisa dibuka oleh akun admin.',
              icon: Icons.lock_outline,
            )
          : Column(
              children: [
                _buildFilterRow(),
                Expanded(
                  child: RefreshIndicator(
                    onRefresh: _reload,
                    child: _buildList(context.watch<AdminUserProvider>()),
                  ),
                ),
              ],
            ),
    );
  }

  Future<void> _reload() => context.read<AdminUserProvider>().loadUsers();

  Widget _buildFilterRow() {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.md,
        AppSpacing.sm,
        AppSpacing.md,
        AppSpacing.sm,
      ),
      child: Row(
        children: [
          _filterChip(label: 'Semua', value: null),
          for (final status in AccountStatus.values) ...[
            const SizedBox(width: AppSpacing.sm),
            _filterChip(label: status.label, value: status),
          ],
        ],
      ),
    );
  }

  Widget _filterChip({required String label, required AccountStatus? value}) {
    return ChoiceChip(
      label: Text(label),
      selected: _filter == value,
      onSelected: (selected) {
        setState(() => _filter = selected ? value : null);
      },
    );
  }

  Widget _buildList(AdminUserProvider provider) {
    if (provider.isLoading) {
      return _scrollable(
        const LoadingView(message: 'Memuat daftar pengguna...'),
      );
    }
    if (provider.hasFailed) {
      return _scrollable(
        ErrorStateView(message: provider.errorMessage ?? '', onRetry: _reload),
      );
    }

    final users = provider.users
        .where((user) => _filter == null || user.accountStatus == _filter)
        .toList();
    final isBusy = provider.processingUserId != null;

    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.md,
        AppSpacing.sm,
        AppSpacing.md,
        AppSpacing.md,
      ),
      children: [
        if (isBusy)
          const Padding(
            padding: EdgeInsets.only(bottom: AppSpacing.sm),
            child: LinearProgressIndicator(minHeight: 3),
          ),
        if (users.isEmpty)
          EmptyStateView(
            title: _filter == null
                ? 'Belum ada pengguna'
                : 'Tidak ada pengguna berstatus ${_filter!.label}',
            message: _filter == null
                ? 'Akun yang terdaftar akan muncul di sini.'
                : null,
            icon: Icons.groups_outlined,
          )
        else ...[
          Semantics(
            header: true,
            child: Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.sm),
              child: Text(
                '${users.length} pengguna',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ),
          ),
          for (final user in users) ...[
            _UserCard(
              user: user,
              isBusy: isBusy,
              onChangeStatus: _changeStatus,
            ),
            const SizedBox(height: AppSpacing.md),
          ],
        ],
      ],
    );
  }

  Widget _scrollable(Widget child) {
    return LayoutBuilder(
      builder: (context, constraints) => SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: constraints.maxHeight),
          child: Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: AppSpacing.xl),
              child: child,
            ),
          ),
        ),
      ),
    );
  }
}

/// Kartu satu pengguna: identitas, status, performa, dan aksi.
class _UserCard extends StatelessWidget {
  const _UserCard({
    required this.user,
    required this.isBusy,
    required this.onChangeStatus,
  });

  final AdminUserSummary user;

  /// `true` saat ada aksi lain yang sedang dikirim.
  final bool isBusy;

  final void Function(AdminUserSummary user, AccountStatus target)
  onChangeStatus;

  bool get _canModerate => user.role != UserRole.admin;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final status = user.accountStatus;
    final reason = user.statusReason;

    final primaryAction = switch (status) {
      AccountStatus.active => (AccountStatus.suspended, 'Suspend'),
      AccountStatus.suspended => (AccountStatus.active, 'Aktifkan kembali'),
      AccountStatus.blacklisted => (AccountStatus.active, 'Aktifkan kembali'),
    };
    final secondaryAction = switch (status) {
      AccountStatus.active => (AccountStatus.blacklisted, 'Blacklist'),
      AccountStatus.suspended => (AccountStatus.blacklisted, 'Blacklist'),
      AccountStatus.blacklisted => (AccountStatus.suspended, 'Suspend'),
    };

    return AppCard(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              AppAvatar(name: user.fullName, size: 44),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      user.fullName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleMedium,
                    ),
                    Text(
                      user.email,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Flexible(
                child: AdminLabelChip(
                  label: switch (user.role) {
                    UserRole.orangTua => 'Orang tua',
                    UserRole.pengajar => 'Pengajar',
                    UserRole.admin => 'Admin',
                  },
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              _StatusChip(status: status),
              Text(
                'Bergabung ${user.joinedLabel ?? '-'}',
                style: theme.textTheme.bodySmall,
              ),
              if (user.role == UserRole.pengajar)
                AdminLabelChip(
                  label: user.isVerified ? 'Terverifikasi' : 'Belum verifikasi',
                  background: user.isVerified
                      ? AppColors.successSurface
                      : AppColors.infoSurface,
                  foreground: user.isVerified
                      ? AppColors.success
                      : AppColors.primaryDark,
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          _PerformanceLines(user: user),
          if (reason != null)
            Padding(
              padding: const EdgeInsets.only(top: AppSpacing.sm),
              child: AdminDetailLine(
                icon: Icons.notes_outlined,
                text: 'Alasan admin: $reason',
              ),
            ),
          const SizedBox(height: AppSpacing.md),
          if (_canModerate)
            Row(
              children: [
                Expanded(
                  child: AdminActionButton(
                    label: primaryAction.$2,
                    icon: _actionIcon(primaryAction.$1),
                    color: _actionColor(primaryAction.$1),
                    onPressed: isBusy
                        ? null
                        : () => onChangeStatus(user, primaryAction.$1),
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: AdminActionButton(
                    label: secondaryAction.$2,
                    icon: _actionIcon(secondaryAction.$1),
                    color: _actionColor(secondaryAction.$1),
                    onPressed: isBusy
                        ? null
                        : () => onChangeStatus(user, secondaryAction.$1),
                  ),
                ),
              ],
            )
          else
            Text(
              'Status akun admin tidak bisa diubah dari aplikasi.',
              style: theme.textTheme.bodySmall,
            ),
        ],
      ),
    );
  }

  static Color _actionColor(AccountStatus status) => switch (status) {
    AccountStatus.active => AppColors.success,
    AccountStatus.suspended => AppColors.warning,
    AccountStatus.blacklisted => AppColors.danger,
  };

  static IconData _actionIcon(AccountStatus status) => switch (status) {
    AccountStatus.active => Icons.undo,
    AccountStatus.suspended => Icons.pause_circle_outline,
    AccountStatus.blacklisted => Icons.block,
  };
}

/// Baris ringkasan performa sesuai peran pengguna.
class _PerformanceLines extends StatelessWidget {
  const _PerformanceLines({required this.user});

  final AdminUserSummary user;

  @override
  Widget build(BuildContext context) {
    final rating = user.avgRatingAsTeacher;

    return Container(
      padding: const EdgeInsets.all(AppSpacing.sm + 2),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _StatLine(
            icon: Icons.shopping_bag_outlined,
            text: switch (user.role) {
              UserRole.orangTua =>
                '${user.totalBookingsAsParent} pesanan sebagai orang tua',
              UserRole.pengajar =>
                '${user.completedBookingsAsTeacher} dari ${user.totalBookingsAsTeacher} pesanan selesai',
              UserRole.admin => 'Akun admin',
            },
          ),
          if (user.role == UserRole.pengajar) ...[
            const SizedBox(height: AppSpacing.xs + 2),
            _StatLine(
              icon: Icons.star_outline,
              text: rating == null
                  ? 'Belum ada ulasan'
                  : 'Rating ${user.ratingLabel} dari ${user.reviewCountAsTeacher} ulasan',
            ),
          ],
          if (user.role == UserRole.orangTua) ...[
            const SizedBox(height: AppSpacing.xs + 2),
            _StatLine(
              icon: Icons.rate_review_outlined,
              text: '${user.reviewCountGivenAsParent} ulasan ditulis',
            ),
          ],
        ],
      ),
    );
  }
}

class _StatLine extends StatelessWidget {
  const _StatLine({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 18, color: AppColors.textSecondary),
        const SizedBox(width: AppSpacing.sm),
        Expanded(
          child: Text(
            text,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(height: 1.4),
          ),
        ),
      ],
    );
  }
}

class _StatusChip extends StatelessWidget {
  const _StatusChip({required this.status});

  final AccountStatus status;

  @override
  Widget build(BuildContext context) {
    final (Color background, Color foreground) = switch (status) {
      AccountStatus.active => (AppColors.successSurface, AppColors.success),
      AccountStatus.suspended => (AppColors.warningSurface, AppColors.warning),
      AccountStatus.blacklisted => (AppColors.dangerSurface, AppColors.danger),
    };

    return Semantics(
      label: 'Status akun ${status.label}',
      excludeSemantics: true,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          color: background,
          borderRadius: BorderRadius.circular(999),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 6,
              height: 6,
              decoration: BoxDecoration(
                color: foreground,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 6),
            Text(
              status.label,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: foreground,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Dialog konfirmasi perubahan status. Mengembalikan alasan yang diisi
/// (boleh kosong), atau `null` bila dibatalkan.
class _StatusConfirmDialog extends StatefulWidget {
  const _StatusConfirmDialog({required this.user, required this.target});

  final AdminUserSummary user;
  final AccountStatus target;

  @override
  State<_StatusConfirmDialog> createState() => _StatusConfirmDialogState();
}

class _StatusConfirmDialogState extends State<_StatusConfirmDialog> {
  final _reasonController = TextEditingController();

  @override
  void dispose() {
    _reasonController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isReactivation = widget.target == AccountStatus.active;
    final confirmColor = _UserCard._actionColor(widget.target);
    final confirmLabel = isReactivation
        ? 'Aktifkan kembali'
        : widget.target.label;

    return AlertDialog(
      title: Text('$confirmLabel akun ini?'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Status akun ${widget.user.fullName} akan diubah menjadi '
            '${widget.target.label}.',
          ),
          const SizedBox(height: AppSpacing.md),
          TextField(
            key: const Key('admin-status-reason'),
            controller: _reasonController,
            minLines: 2,
            maxLines: 4,
            maxLength: 300,
            textCapitalization: TextCapitalization.sentences,
            decoration: const InputDecoration(
              labelText: 'Alasan',
              hintText: 'Tulis alasan perubahan ini (opsional)',
              border: OutlineInputBorder(),
              alignLabelWithHint: true,
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Batal'),
        ),
        FilledButton(
          style: FilledButton.styleFrom(backgroundColor: confirmColor),
          onPressed: () => Navigator.of(context).pop(_reasonController.text),
          child: Text(confirmLabel),
        ),
      ],
    );
  }
}
