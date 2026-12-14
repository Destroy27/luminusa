import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/user_profile.dart';
import '../../models/user_role.dart';
import '../../providers/auth_provider.dart';
import '../../theme/app_spacing.dart';
import '../../widgets/app_card.dart';
import '../../widgets/state_views.dart';

/// Panel admin untuk meninjau pengajar (T09).
class AdminVerificationScreen extends StatefulWidget {
  const AdminVerificationScreen({super.key});

  @override
  State<AdminVerificationScreen> createState() => _AdminVerificationScreenState();
}

class _AdminVerificationScreenState extends State<AdminVerificationScreen> {
  late Future<List<UserProfile>> _future;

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
    final ok = await provider.verifyTeacher(userId: teacher.id, verified: verified);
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
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<AuthProvider>();
    final profile = provider.profile;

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
                    return const LoadingView(message: 'Memuat daftar pengajar...');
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

                  return ListView.separated(
                    padding: const EdgeInsets.all(AppSpacing.md),
                    itemCount: items.length,
                    separatorBuilder: (context, index) =>
                        const SizedBox(height: AppSpacing.md),
                    itemBuilder: (context, index) {
                      final teacher = items[index];
                      return AppCard(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Row(
                              children: [
                                CircleAvatar(
                                  child: Text(teacher.initials),
                                ),
                                const SizedBox(width: AppSpacing.sm),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        teacher.fullName,
                                        style: Theme.of(context).textTheme.titleMedium,
                                      ),
                                      Text(
                                        teacher.email,
                                        style: Theme.of(context).textTheme.bodySmall,
                                      ),
                                    ],
                                  ),
                                ),
                                const Chip(label: Text('Menunggu')),
                              ],
                            ),
                            const SizedBox(height: AppSpacing.md),
                            _Row(label: 'Mapel', value: teacher.subjectsLabel),
                            const SizedBox(height: AppSpacing.xs),
                            _Row(label: 'Tarif', value: teacher.hourlyRateLabel),
                            const SizedBox(height: AppSpacing.xs),
                            _Row(label: 'Lokasi', value: teacher.locationName ?? '-'),
                            const SizedBox(height: AppSpacing.xs),
                            _Row(label: 'Bio', value: teacher.bio ?? '-'),
                            const SizedBox(height: AppSpacing.md),
                            if (teacher.ktmUrl != null)
                              ClipRRect(
                                borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
                                child: Image.network(
                                  teacher.ktmUrl!,
                                  height: 180,
                                  width: double.infinity,
                                  fit: BoxFit.cover,
                                  errorBuilder: (context, error, stackTrace) {
                                    return Container(
                                      height: 100,
                                      alignment: Alignment.center,
                                      color: Theme.of(context).colorScheme.surfaceContainerHighest,
                                      child: const Text('Foto KTM tidak bisa dimuat.'),
                                    );
                                  },
                                ),
                              )
                            else
                              const InlineMessage(
                                message: 'Pengajar ini belum mengunggah foto KTM.',
                                kind: MessageKind.info,
                              ),
                            const SizedBox(height: AppSpacing.md),
                            Row(
                              children: [
                                Expanded(
                                  child: OutlinedButton.icon(
                                    onPressed: provider.isBusy
                                        ? null
                                        : () => _setVerified(teacher, false),
                                    icon: const Icon(Icons.close),
                                    label: const Text('Tolak'),
                                  ),
                                ),
                                const SizedBox(width: AppSpacing.sm),
                                Expanded(
                                  child: FilledButton.icon(
                                    onPressed: provider.isBusy
                                        ? null
                                        : () => _setVerified(teacher, true),
                                    icon: const Icon(Icons.check),
                                    label: const Text('Setujui'),
                                  ),
                                ),
                              ],
                            ),
                          ],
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

class _Row extends StatelessWidget {
  const _Row({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(width: 72, child: Text(label, style: theme.textTheme.bodySmall)),
        Expanded(child: Text(value, style: theme.textTheme.bodyMedium)),
      ],
    );
  }
}
