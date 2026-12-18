import 'dart:async';

import 'package:flutter/material.dart';

import '../../models/booking.dart';
import '../../providers/booking_provider.dart';
import '../../repositories/booking_repository.dart';
import '../../theme/app_spacing.dart';
import '../../widgets/app_card.dart';

class TeacherBookingListScreen extends StatefulWidget {
  const TeacherBookingListScreen({
    super.key,
    required this.teacherId,
    this.repository,
  });

  final String teacherId;
  final BookingRepository? repository;

  @override
  State<TeacherBookingListScreen> createState() =>
      _TeacherBookingListScreenState();
}

class _TeacherBookingListScreenState extends State<TeacherBookingListScreen> {
  late final BookingProvider _provider = BookingProvider(
    repository: widget.repository,
  );

  @override
  void initState() {
    super.initState();
    _provider.addListener(_handleProviderChange);
    unawaited(_provider.loadTeacherBookings(widget.teacherId));
  }

  void _handleProviderChange() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _provider.removeListener(_handleProviderChange);
    _provider.dispose();
    super.dispose();
  }

  Future<void> _runAction(
    String bookingId,
    Future<bool> Function(String) action,
    String successMessage,
  ) async {
    final succeeded = await action(bookingId);
    if (succeeded && mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(successMessage)));
    }
  }

  Future<void> _reload() => _provider.loadTeacherBookings(widget.teacherId);

  @override
  Widget build(BuildContext context) {
    final bookings = _provider.teacherBookings;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Pesanan masuk'),
        actions: [
          IconButton(
            tooltip: 'Muat ulang',
            onPressed: _provider.isLoadingTeacherBookings ? null : _reload,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: _provider.isLoadingTeacherBookings && bookings.isEmpty
          ? const Center(child: CircularProgressIndicator())
          : _provider.teacherBookingsError != null && bookings.isEmpty
          ? _buildLoadError()
          : RefreshIndicator(
              onRefresh: _reload,
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(AppSpacing.md),
                children: [
                  if (_provider.teacherBookingsError != null)
                    _buildInlineError(_provider.teacherBookingsError!),
                  if (bookings.isEmpty)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: AppSpacing.xl),
                      child: Column(
                        children: [
                          Icon(Icons.inbox_outlined, size: 48),
                          SizedBox(height: AppSpacing.md),
                          Text('Belum ada pesanan masuk.'),
                        ],
                      ),
                    ),
                  for (final booking in bookings) ...[
                    _TeacherBookingCard(
                      booking: booking,
                      isUpdating: _provider.isUpdatingTeacherBooking,
                      onAccept: () => _runAction(
                        booking.id,
                        _provider.acceptTeacherBooking,
                        'Pesanan berhasil diterima.',
                      ),
                      onReject: () => _runAction(
                        booking.id,
                        _provider.rejectTeacherBooking,
                        'Pesanan berhasil ditolak.',
                      ),
                      onComplete: () => _runAction(
                        booking.id,
                        _provider.completeTeacherBooking,
                        'Sesi berhasil ditandai selesai.',
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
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
            Text(_provider.teacherBookingsError!, textAlign: TextAlign.center),
            const SizedBox(height: AppSpacing.md),
            OutlinedButton.icon(
              onPressed: _provider.isLoadingTeacherBookings ? null : _reload,
              icon: const Icon(Icons.refresh),
              label: const Text('Coba lagi'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInlineError(String message) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.md),
      child: Text(
        message,
        style: TextStyle(color: Theme.of(context).colorScheme.error),
      ),
    );
  }
}

class _TeacherBookingCard extends StatelessWidget {
  const _TeacherBookingCard({
    required this.booking,
    required this.isUpdating,
    required this.onAccept,
    required this.onReject,
    required this.onComplete,
  });

  final Booking booking;
  final bool isUpdating;
  final VoidCallback onAccept;
  final VoidCallback onReject;
  final VoidCallback onComplete;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final localizations = MaterialLocalizations.of(context);
    final date = booking.scheduledAt;
    final dateLabel =
        '${date.day.toString().padLeft(2, '0')}/'
        '${date.month.toString().padLeft(2, '0')}/${date.year}';
    final startTime = localizations.formatTimeOfDay(
      TimeOfDay.fromDateTime(booking.scheduledAt),
    );
    final endTime = localizations.formatTimeOfDay(
      TimeOfDay.fromDateTime(booking.endAt),
    );

    return AppCard(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  booking.subject,
                  style: theme.textTheme.titleMedium,
                ),
              ),
              Chip(label: Text(booking.status.label)),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Text('Tanggal: $dateLabel'),
          Text('Waktu: $startTime–$endTime'),
          if (booking.notes != null && booking.notes!.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.sm),
            Text('Catatan orang tua: ${booking.notes}'),
          ],
          if (booking.status == BookingStatus.menunggu) ...[
            const SizedBox(height: AppSpacing.sm),
            Wrap(
              alignment: WrapAlignment.end,
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.xs,
              children: [
                OutlinedButton.icon(
                  onPressed: isUpdating ? null : onReject,
                  icon: const Icon(Icons.close),
                  label: const Text('Tolak'),
                ),
                FilledButton.icon(
                  onPressed: isUpdating ? null : onAccept,
                  icon: const Icon(Icons.check),
                  label: const Text('Terima'),
                ),
              ],
            ),
          ],
          if (booking.status == BookingStatus.diterima) ...[
            const SizedBox(height: AppSpacing.sm),
            Align(
              alignment: Alignment.centerRight,
              child: FilledButton.icon(
                onPressed: isUpdating ? null : onComplete,
                icon: const Icon(Icons.task_alt),
                label: const Text('Tandai selesai'),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
