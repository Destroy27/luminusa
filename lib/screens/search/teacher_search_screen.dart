import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/teacher.dart';
import '../../models/user_profile.dart';
import '../../models/user_role.dart';
import '../../providers/auth_provider.dart';
import '../../providers/teacher_search_provider.dart';
import '../../repositories/teacher_repository.dart';
import '../booking/booking_form_screen.dart';
import '../teacher_detail/teacher_detail_screen.dart';
import '../../services/location_service.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_spacing.dart';
import '../../widgets/app_card.dart';
import '../../widgets/state_views.dart';

class TeacherSearchScreen extends StatelessWidget {
  const TeacherSearchScreen({super.key, this.repository, this.locationService});

  final TeacherRepository? repository;
  final LocationService? locationService;

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider<TeacherSearchProvider>(
      create: (_) => TeacherSearchProvider(
        repository: repository,
        locationService: locationService,
      )..search(),
      child: const _TeacherSearchView(),
    );
  }
}

class _TeacherSearchView extends StatefulWidget {
  const _TeacherSearchView();

  @override
  State<_TeacherSearchView> createState() => _TeacherSearchViewState();
}

class _TeacherSearchViewState extends State<_TeacherSearchView> {
  final TextEditingController _subjectController = TextEditingController();

  @override
  void dispose() {
    _subjectController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<TeacherSearchProvider>();

    return Scaffold(
      appBar: AppBar(title: const Text('Cari pengajar')),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.md,
                AppSpacing.md,
                AppSpacing.md,
                AppSpacing.sm,
              ),
              child: Column(
                children: [
                  TextField(
                    controller: _subjectController,
                    textInputAction: TextInputAction.search,
                    onSubmitted: (_) => _search(provider),
                    decoration: InputDecoration(
                      labelText: 'Mata pelajaran',
                      hintText: 'Contoh: Matematika',
                      prefixIcon: const Icon(Icons.search),
                      suffixIcon: IconButton(
                        onPressed: _subjectController.text.isEmpty
                            ? null
                            : () {
                                _subjectController.clear();
                                provider.setSubject('');
                                provider.search();
                                setState(() {});
                              },
                        icon: const Icon(Icons.close),
                        tooltip: 'Hapus mata pelajaran',
                      ),
                    ),
                    onChanged: (_) => setState(() {}),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: provider.isLoading
                              ? null
                              : () => _chooseSchedule(provider),
                          icon: const Icon(Icons.calendar_month_outlined),
                          label: Text(
                            provider.availableAt == null
                                ? 'Pilih jadwal'
                                : _formatSchedule(provider.availableAt!),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ),
                      if (provider.availableAt != null)
                        IconButton(
                          onPressed: provider.isLoading
                              ? null
                              : () {
                                  provider.setAvailableAt(null);
                                  provider.search();
                                },
                          tooltip: 'Hapus jadwal',
                          icon: const Icon(Icons.close),
                        ),
                    ],
                  ),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Urutkan terdekat'),
                    subtitle: const Text('Gunakan lokasi perangkat'),
                    value: provider.sortNearestFirst,
                    onChanged: provider.isLoading
                        ? null
                        : (value) {
                            provider.setSubject(_subjectController.text);
                            provider.search(nearestFirst: value);
                          },
                  ),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      onPressed: provider.isLoading
                          ? null
                          : () => _search(provider),
                      icon: const Icon(Icons.search),
                      label: const Text('Cari pengajar'),
                    ),
                  ),
                ],
              ),
            ),
            const Divider(height: 1),
            Expanded(child: _buildResults(provider)),
          ],
        ),
      ),
    );
  }

  Widget _buildResults(TeacherSearchProvider provider) {
    if (provider.isLoading) {
      return const LoadingView(message: 'Memuat daftar pengajar...');
    }
    final errorMessage = provider.errorMessage;
    if (errorMessage != null) {
      return ErrorStateView(
        message: errorMessage,
        onRetry: () => provider.search(),
      );
    }
    if (provider.teachers.isEmpty) {
      return const EmptyStateView(
        title: 'Pengajar belum ditemukan',
        message: 'Coba ubah mata pelajaran atau jadwal yang dipilih.',
        icon: Icons.search_off,
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.all(AppSpacing.md),
      itemCount: provider.teachers.length,
      separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.sm),
      itemBuilder: (context, index) =>
          _TeacherTile(teacher: provider.teachers[index]),
    );
  }

  void _search(TeacherSearchProvider provider) {
    provider.setSubject(_subjectController.text);
    provider.search();
  }

  Future<void> _chooseSchedule(TeacherSearchProvider provider) async {
    final now = DateTime.now();
    final current = provider.availableAt ?? now;
    final date = await showDatePicker(
      context: context,
      initialDate: current.isBefore(now) ? now : current,
      firstDate: DateTime(now.year, now.month, now.day),
      lastDate: DateTime(now.year + 2),
    );
    if (date == null || !mounted) return;

    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(current),
    );
    if (time == null || !mounted) return;

    provider.setAvailableAt(
      DateTime(date.year, date.month, date.day, time.hour, time.minute),
    );
    provider.setSubject(_subjectController.text);
    await provider.search();
  }

  String _formatSchedule(DateTime value) {
    final local = value.toLocal();
    final day = local.day.toString().padLeft(2, '0');
    final month = local.month.toString().padLeft(2, '0');
    final hour = local.hour.toString().padLeft(2, '0');
    final minute = local.minute.toString().padLeft(2, '0');
    return '$day/$month/${local.year} $hour:$minute';
  }
}

class _TeacherTile extends StatelessWidget {
  const _TeacherTile({required this.teacher});

  final Teacher teacher;

  @override
  Widget build(BuildContext context) {
    final initial = teacher.fullName.trim().isEmpty
        ? '?'
        : teacher.fullName.trim()[0].toUpperCase();
    final details = <String>[];
    if (teacher.subjects.isNotEmpty) {
      details.add('Mapel: ${teacher.subjects.join(', ')}');
    }
    if (teacher.locationName != null) {
      details.add('Lokasi: ${teacher.locationName}');
    }
    if (teacher.hourlyRate != null) {
      details.add('Tarif: Rp ${_formatRate(teacher.hourlyRate!)} per jam');
    }

    return AppCard(
      padding: const EdgeInsets.all(AppSpacing.md),
      onTap: () {
        Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => TeacherDetailScreen(
              teacher: teacher,
              onBook: () => _openBookingForm(context, teacher),
            ),
          ),
        );
      },
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CircleAvatar(
            backgroundColor: AppColors.infoSurface,
            foregroundColor: AppColors.primaryDark,
            child: Text(initial),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  teacher.fullName.isEmpty ? 'Pengajar' : teacher.fullName,
                  style: Theme.of(context).textTheme.titleSmall,
                ),
                const SizedBox(height: AppSpacing.xs),
                for (final detail in details)
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Text(detail),
                  ),
                if (details.isEmpty) const Text('Informasi pengajar terbatas.'),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _openBookingForm(BuildContext context, Teacher teacher) {
    if (!context.mounted) return;
    final profile = _tryReadAuthProvider(context)?.profile;
    if (profile == null ||
        profile.id.trim().isEmpty ||
        profile.role != UserRole.orangTua) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            content: Text('Masuk sebagai orang tua untuk memesan sesi.'),
          ),
        );
      return;
    }

    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => BookingFormScreen(
          teacher: UserProfile(
            id: teacher.id,
            email: '',
            fullName: teacher.fullName,
            role: UserRole.pengajar,
            photoUrl: teacher.photoUrl,
            isVerified: true,
            bio: teacher.bio,
            subjects: teacher.subjects,
            hourlyRate: teacher.hourlyRate,
            locationName: teacher.locationName,
            latitude: teacher.latitude,
            longitude: teacher.longitude,
          ),
          parentId: profile.id,
        ),
      ),
    );
  }

  AuthProvider? _tryReadAuthProvider(BuildContext context) {
    try {
      return Provider.of<AuthProvider>(context, listen: false);
    } on ProviderNotFoundException {
      return null;
    }
  }

  String _formatRate(int value) {
    final digits = value.toString();
    final formatted = StringBuffer();
    for (var index = 0; index < digits.length; index++) {
      final digitsRemaining = digits.length - index;
      formatted.write(digits[index]);
      if (digitsRemaining > 1 && digitsRemaining % 3 == 1) {
        formatted.write('.');
      }
    }
    return formatted.toString();
  }
}
