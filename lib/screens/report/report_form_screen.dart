import 'dart:async';

import 'package:flutter/material.dart';

import '../../models/booking.dart';
import '../../providers/report_provider.dart';
import '../../repositories/booking_repository.dart';
import '../../repositories/report_draft_repository.dart';
import '../../repositories/report_repository.dart';
import '../../theme/app_spacing.dart';
import '../../widgets/app_card.dart';

class ReportFormScreen extends StatefulWidget {
  const ReportFormScreen({
    super.key,
    required this.teacherId,
    this.bookingRepository,
    this.reportRepository,
    this.draftRepository,
  });

  final String teacherId;
  final BookingRepository? bookingRepository;
  final ReportRepository? reportRepository;
  final ReportDraftRepository? draftRepository;

  @override
  State<ReportFormScreen> createState() => _ReportFormScreenState();
}

class _ReportFormScreenState extends State<ReportFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _materialController = TextEditingController();
  final _notesController = TextEditingController();

  late final ReportProvider _provider = ReportProvider(
    teacherId: widget.teacherId,
    bookingRepository: widget.bookingRepository,
    reportRepository: widget.reportRepository,
    draftRepository: widget.draftRepository,
  );

  @override
  void initState() {
    super.initState();
    _provider.addListener(_handleProviderChange);
    unawaited(_provider.loadTeacherBookings());
  }

  void _handleProviderChange() {
    final draft = _provider.draft;
    if (_materialController.text != draft.material) {
      _materialController.text = draft.material;
    }
    if (_notesController.text != draft.notes) {
      _notesController.text = draft.notes;
    }
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _provider.removeListener(_handleProviderChange);
    _provider.dispose();
    _materialController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final saved = await _provider.saveReport();
    if (saved && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Laporan berhasil dikirim.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Isi laporan sesi')),
      body: _provider.isLoadingBookings && _provider.completedBookings.isEmpty
          ? const Center(child: CircularProgressIndicator())
          : _provider.errorMessage != null &&
                _provider.completedBookings.isEmpty
          ? _buildLoadError()
          : _provider.completedBookings.isEmpty
          ? _buildEmptyState()
          : Form(
              key: _formKey,
              child: ListView(
                padding: const EdgeInsets.all(AppSpacing.md),
                children: [
                  if (_provider.errorMessage != null)
                    _MessageBanner(
                      message: _provider.errorMessage!,
                      isError: true,
                    ),
                  DropdownButtonFormField<String>(
                    key: ValueKey(_provider.selectedBooking?.id),
                    initialValue: _provider.selectedBooking?.id,
                    isExpanded: true,
                    decoration: const InputDecoration(
                      labelText: 'Sesi selesai',
                      prefixIcon: Icon(Icons.event_available_outlined),
                    ),
                    items: [
                      for (final booking in _provider.completedBookings)
                        DropdownMenuItem(
                          value: booking.id,
                          child: Text(
                            '${booking.subject} · ${_formatDate(booking.scheduledAt)}',
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                    ],
                    onChanged:
                        _provider.isSaving || _provider.isLoadingSelection
                        ? null
                        : (bookingId) {
                            if (bookingId != null) {
                              unawaited(_provider.selectBooking(bookingId));
                            }
                          },
                  ),
                  if (_provider.isLoadingSelection) ...[
                    const SizedBox(height: AppSpacing.lg),
                    const Center(child: CircularProgressIndicator()),
                  ] else if (_provider.selectedBooking != null) ...[
                    const SizedBox(height: AppSpacing.md),
                    _buildSelectedBooking(_provider.selectedBooking!),
                    const SizedBox(height: AppSpacing.md),
                    if (_provider.existingReport != null)
                      _buildAlreadySubmitted(theme)
                    else
                      _buildReportFields(theme),
                  ],
                ],
              ),
            ),
    );
  }

  Widget _buildLoadError() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(_provider.errorMessage!, textAlign: TextAlign.center),
            const SizedBox(height: AppSpacing.md),
            OutlinedButton.icon(
              onPressed: _provider.isLoadingBookings
                  ? null
                  : _provider.loadTeacherBookings,
              icon: const Icon(Icons.refresh),
              label: const Text('Coba lagi'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.assignment_outlined, size: 48),
            const SizedBox(height: AppSpacing.md),
            const Text(
              'Belum ada sesi selesai yang dapat dibuatkan laporan.',
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: AppSpacing.md),
            OutlinedButton.icon(
              onPressed: _provider.isLoadingBookings
                  ? null
                  : _provider.loadTeacherBookings,
              icon: const Icon(Icons.refresh),
              label: const Text('Muat ulang'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSelectedBooking(Booking booking) {
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(booking.subject, style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: AppSpacing.xs),
          Text('Tanggal sesi: ${_formatDate(booking.scheduledAt)}'),
          Text('Status: ${booking.status.label}'),
        ],
      ),
    );
  }

  Widget _buildAlreadySubmitted(ThemeData theme) {
    final report = _provider.existingReport!;
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.check_circle_outline, color: theme.colorScheme.primary),
          const SizedBox(height: AppSpacing.sm),
          Text(
            'Laporan untuk sesi ini sudah dikirim.',
            style: theme.textTheme.titleMedium,
          ),
          const SizedBox(height: AppSpacing.sm),
          Text('Materi: ${report.material}'),
          Text('Tingkat pemahaman: ${report.understandingLevel} dari 5'),
          if (report.notes != null && report.notes!.trim().isNotEmpty)
            Text('Catatan: ${report.notes}'),
          if (_provider.draftError != null) ...[
            const SizedBox(height: AppSpacing.sm),
            _MessageBanner(message: _provider.draftError!, isError: false),
          ],
        ],
      ),
    );
  }

  Widget _buildReportFields(ThemeData theme) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (_provider.selectionError != null) ...[
          _MessageBanner(message: _provider.selectionError!, isError: true),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton.icon(
              onPressed: _provider.isLoadingSelection
                  ? null
                  : () =>
                        _provider.selectBooking(_provider.selectedBooking!.id),
              icon: const Icon(Icons.refresh),
              label: const Text('Periksa lagi'),
            ),
          ),
        ],
        if (_provider.draftError != null) ...[
          _MessageBanner(message: _provider.draftError!, isError: true),
          const SizedBox(height: AppSpacing.md),
        ],
        TextFormField(
          controller: _materialController,
          textCapitalization: TextCapitalization.sentences,
          maxLength: 160,
          decoration: const InputDecoration(
            labelText: 'Materi yang dipelajari',
            hintText: 'Contoh: Pecahan sederhana',
            prefixIcon: Icon(Icons.menu_book_outlined),
          ),
          validator: (value) => value == null || value.trim().isEmpty
              ? 'Materi yang dipelajari wajib diisi.'
              : null,
          onChanged: _provider.updateMaterial,
        ),
        const SizedBox(height: AppSpacing.md),
        DropdownButtonFormField<int>(
          key: ValueKey(
            '${_provider.selectedBooking?.id}-'
            '${_provider.draft.understandingLevel}',
          ),
          initialValue: _provider.draft.understandingLevel,
          isExpanded: true,
          decoration: const InputDecoration(
            labelText: 'Tingkat pemahaman',
            prefixIcon: Icon(Icons.trending_up),
          ),
          items: [
            for (var level = 1; level <= 5; level++)
              DropdownMenuItem(
                value: level,
                child: Text('$level dari 5${_understandingLabel(level)}'),
              ),
          ],
          onChanged: (level) {
            if (level != null) {
              _provider.updateUnderstandingLevel(level);
            }
          },
        ),
        const SizedBox(height: AppSpacing.md),
        TextFormField(
          controller: _notesController,
          textCapitalization: TextCapitalization.sentences,
          maxLines: 4,
          maxLength: 500,
          decoration: const InputDecoration(
            labelText: 'Catatan untuk orang tua (opsional)',
            hintText: 'Ceritakan perkembangan atau hal yang perlu diperhatikan',
            alignLabelWithHint: true,
            prefixIcon: Icon(Icons.notes_outlined),
          ),
          onChanged: _provider.updateNotes,
        ),
        const SizedBox(height: AppSpacing.md),
        Text(
          'Draf disimpan otomatis di perangkat ini.',
          style: theme.textTheme.bodySmall,
        ),
        const SizedBox(height: AppSpacing.md),
        FilledButton.icon(
          onPressed: _provider.isSaving || _provider.isLoadingSelection
              ? null
              : _submit,
          icon: _provider.isSaving
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Icon(Icons.send_outlined),
          label: Text(_provider.isSaving ? 'Mengirim...' : 'Kirim laporan'),
        ),
      ],
    );
  }

  String _formatDate(DateTime date) =>
      '${date.day.toString().padLeft(2, '0')}/'
      '${date.month.toString().padLeft(2, '0')}/${date.year}';

  String _understandingLabel(int level) {
    return switch (level) {
      1 => ' · Perlu bimbingan',
      2 => ' · Mulai memahami',
      3 => ' · Cukup memahami',
      4 => ' · Memahami dengan baik',
      5 => ' · Sangat memahami',
      _ => '',
    };
  }
}

class _MessageBanner extends StatelessWidget {
  const _MessageBanner({required this.message, required this.isError});

  final String message;
  final bool isError;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = isError
        ? theme.colorScheme.errorContainer
        : theme.colorScheme.primaryContainer;
    final foreground = isError
        ? theme.colorScheme.onErrorContainer
        : theme.colorScheme.onPrimaryContainer;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
      ),
      child: Text(message, style: TextStyle(color: foreground)),
    );
  }
}
