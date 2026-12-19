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
    final theme = Theme.of(context);

    return Scaffold(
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
                  Container(
                    width: double.infinity,
                    height: 104,
                    padding: const EdgeInsets.all(AppSpacing.md),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
                      gradient: const LinearGradient(
                        colors: [Color(0xFF4A7BFF), Color(0xFFA855F7)],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                'Temukan pengajar terbaik',
                                style: theme.textTheme.titleMedium?.copyWith(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'Sesuaikan mapel, jadwal, dan lokasi',
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: Colors.white.withValues(alpha: 0.88),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const Icon(
                          Icons.school_outlined,
                          color: Colors.white,
                          size: 34,
                        ),
                      ],
                    ),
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
                  const SizedBox(height: AppSpacing.xs),
                  Align(
                    alignment: Alignment.centerRight,
                    child: FilterChip(
                      label: const Text('Terdekat'),
                      avatar: const Icon(Icons.near_me_outlined, size: 16),
                      selected: provider.sortNearestFirst,
                      onSelected: provider.isLoading
                          ? null
                          : (value) {
                              provider.setSubject(_subjectController.text);
                              provider.search(nearestFirst: value);
                            },
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        _SubjectCategory(
                          label: 'Matematika',
                          icon: Icons.calculate_outlined,
                          color: const Color(0xFFEDE9FE),
                          iconColor: const Color(0xFF7C3AED),
                          selected: _subjectController.text == 'Matematika',
                          onTap: () => _selectSubject(provider, 'Matematika'),
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        _SubjectCategory(
                          label: 'Bahasa Inggris',
                          icon: Icons.language_outlined,
                          color: const Color(0xFFFFE4E6),
                          iconColor: const Color(0xFFE11D48),
                          selected: _subjectController.text == 'Bahasa Inggris',
                          onTap: () =>
                              _selectSubject(provider, 'Bahasa Inggris'),
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        _SubjectCategory(
                          label: 'IPA',
                          icon: Icons.science_outlined,
                          color: const Color(0xFFDBEAFE),
                          iconColor: const Color(0xFF2563EB),
                          selected: _subjectController.text == 'IPA',
                          onTap: () => _selectSubject(provider, 'IPA'),
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        _SubjectCategory(
                          label: 'Calistung',
                          icon: Icons.menu_book_outlined,
                          color: const Color(0xFFFFEDD5),
                          iconColor: const Color(0xFFEA580C),
                          selected: _subjectController.text == 'Calistung',
                          onTap: () => _selectSubject(provider, 'Calistung'),
                        ),
                      ],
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

  void _selectSubject(TeacherSearchProvider provider, String subject) {
    _subjectController.text = subject;
    provider.setSubject(subject);
    provider.search();
    setState(() {});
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

class _SubjectCategory extends StatelessWidget {
  const _SubjectCategory({
    required this.label,
    required this.icon,
    required this.color,
    required this.iconColor,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final Color color;
  final Color iconColor;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
      child: SizedBox(
        width: 76,
        height: 48,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 28,
              height: 28,
              decoration: BoxDecoration(
                color: color,
                shape: BoxShape.circle,
                border: selected
                    ? Border.all(color: iconColor, width: 2)
                    : null,
              ),
              child: Icon(icon, color: iconColor, size: 16),
            ),
            const SizedBox(height: 4),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.labelSmall?.copyWith(
                color: selected ? iconColor : AppColors.textPrimary,
                fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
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
