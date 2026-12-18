import 'package:flutter/material.dart';

import '../../models/user_profile.dart';
import '../../providers/booking_provider.dart';
import '../../repositories/booking_repository.dart';
import '../../theme/app_spacing.dart';
import '../../widgets/app_button.dart';
import '../../widgets/app_chip.dart';
import '../../widgets/app_text_field.dart';

/// Form pemesanan sesi oleh orang tua (T17).
class BookingFormScreen extends StatefulWidget {
  const BookingFormScreen({
    super.key,
    required this.teacher,
    required this.parentId,
    this.repository,
  });

  final UserProfile teacher;
  final String parentId;
  final BookingRepository? repository;

  @override
  State<BookingFormScreen> createState() => _BookingFormScreenState();
}

class _BookingFormScreenState extends State<BookingFormScreen> {
  static const List<int> _durations = [60, 90, 120];

  late final BookingProvider _provider = BookingProvider(
    repository: widget.repository,
  );
  final _notes = TextEditingController();

  String? _subject;
  DateTime? _date;
  TimeOfDay? _time;
  int _duration = 60;

  @override
  void initState() {
    super.initState();
    _provider.addListener(_handleProviderChange);
  }

  void _handleProviderChange() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _notes.dispose();
    _provider.removeListener(_handleProviderChange);
    _provider.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _date ?? now,
      firstDate: DateUtils.dateOnly(now),
      lastDate: now.add(const Duration(days: 90)),
    );
    if (picked != null && mounted) setState(() => _date = picked);
  }

  Future<void> _pickTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _time ?? const TimeOfDay(hour: 16, minute: 0),
    );
    if (picked != null && mounted) setState(() => _time = picked);
  }

  Future<void> _submit() async {
    final subject = _subject;
    final date = _date;
    final time = _time;

    if (subject == null) return _fail('Pilih mata pelajaran dulu.');
    if (date == null || time == null) {
      return _fail('Pilih tanggal dan jam sesi.');
    }
    final start = DateTime(
      date.year,
      date.month,
      date.day,
      time.hour,
      time.minute,
    );
    if (!start.isAfter(DateTime.now())) {
      return _fail('Jadwal sudah lewat. Pilih waktu lain.');
    }
    final end = start.add(Duration(minutes: _duration));

    final notes = _notes.text.trim();
    final created = await _provider.createBooking(
      parentId: widget.parentId,
      teacherId: widget.teacher.id,
      subject: subject,
      scheduledAt: start,
      endAt: end,
      notes: notes.isEmpty ? null : notes,
    );
    if (!mounted) return;
    if (created) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Permintaan sesi terkirim.')),
      );
      await Navigator.of(context).maybePop(true);
    }
  }

  void _fail(String message) {
    setState(() {
      _provider.errorMessage = message;
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final date = _date;
    final time = _time;

    Widget title(String text) => Padding(
      padding: const EdgeInsets.only(top: AppSpacing.lg, bottom: AppSpacing.sm),
      child: Text(text, style: theme.textTheme.titleMedium),
    );

    return Scaffold(
      appBar: AppBar(title: const Text('Pesan sesi')),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.md),
        children: [
          Text(widget.teacher.fullName, style: theme.textTheme.titleLarge),
          Text('Tarif: ${widget.teacher.hourlyRateLabel}'),
          title('Mata pelajaran'),
          if (widget.teacher.subjects.isEmpty)
            const Text('Pengajar ini belum mengisi mata pelajaran.'),
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: [
              for (final subject in widget.teacher.subjects)
                AppChoiceChip(
                  label: subject,
                  selected: _subject == subject,
                  onSelected: () => setState(() => _subject = subject),
                ),
            ],
          ),
          title('Jadwal'),
          OutlinedButton.icon(
            onPressed: _pickDate,
            icon: const Icon(Icons.calendar_today_outlined),
            label: Text(
              date == null
                  ? 'Pilih tanggal'
                  : '${date.day}/${date.month}/${date.year}',
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          OutlinedButton.icon(
            onPressed: _pickTime,
            icon: const Icon(Icons.schedule),
            label: Text(time == null ? 'Pilih jam' : time.format(context)),
          ),
          title('Durasi'),
          Wrap(
            spacing: AppSpacing.sm,
            children: [
              for (final minutes in _durations)
                AppChoiceChip(
                  label: '$minutes menit',
                  selected: _duration == minutes,
                  onSelected: () => setState(() => _duration = minutes),
                ),
            ],
          ),
          title('Catatan untuk pengajar'),
          AppTextField(
            label: 'Catatan tentang anak (opsional)',
            controller: _notes,
            maxLines: 3,
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (_provider.errorMessage != null) ...[
                Text(
                  _provider.errorMessage!,
                  style: TextStyle(color: theme.colorScheme.error),
                ),
                const SizedBox(height: AppSpacing.sm),
              ],
              AppPrimaryButton(
                label: 'Kirim Permintaan',
                isLoading: _provider.isBusy,
                onPressed: _submit,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
