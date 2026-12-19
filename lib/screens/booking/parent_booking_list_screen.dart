import 'dart:async';

import 'package:flutter/material.dart';

import '../../models/booking.dart';
import '../../providers/booking_provider.dart';
import '../../repositories/booking_repository.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_spacing.dart';
import '../../widgets/app_card.dart';

/// Daftar pesanan sesi milik orang tua (T18).
class ParentBookingListScreen extends StatefulWidget {
  const ParentBookingListScreen({
    super.key,
    required this.parentId,
    this.repository,
    this.parentBookingsStream,
  });

  final String parentId;
  final BookingRepository? repository;
  final ParentBookingsStream? parentBookingsStream;

  @override
  State<ParentBookingListScreen> createState() =>
      _ParentBookingListScreenState();
}

class _ParentBookingListScreenState extends State<ParentBookingListScreen> {
  late final BookingProvider _provider = BookingProvider(
    repository: widget.repository,
    parentBookingsStream: widget.parentBookingsStream,
  );
  BookingStatus? _selectedStatus;

  @override
  void initState() {
    super.initState();
    _provider.addListener(_handleProviderChange);
    unawaited(_provider.watchParentBookings(widget.parentId));
  }

  void _handleProviderChange() {
    if (!mounted) return;
    final acceptedBooking = _provider.takeAcceptedBookingNotification();
    setState(() {});
    if (acceptedBooking != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Pesanan ${acceptedBooking.subject} diterima oleh pengajar.',
            ),
          ),
        );
      });
    }
  }

  @override
  void dispose() {
    _provider.removeListener(_handleProviderChange);
    _provider.dispose();
    super.dispose();
  }

  Future<void> _confirmCancellation(Booking booking) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Batalkan pesanan?'),
        content: const Text(
          'Pesanan yang dibatalkan tidak dapat dikembalikan.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Kembali'),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Ya, batalkan pesanan'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    final cancelled = await _provider.cancelParentBooking(booking.id);
    if (cancelled && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Pesanan berhasil dibatalkan.')),
      );
    }
  }

  Future<void> _reload() => _provider.loadParentBookings(widget.parentId);

  @override
  Widget build(BuildContext context) {
    final allBookings = _provider.parentBookings;
    final bookings = _selectedStatus == null
        ? allBookings
        : allBookings
              .where((booking) => booking.status == _selectedStatus)
              .toList(growable: false);
    final reminders = _provider.upcomingParentReminders;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: _provider.isLoadingParentBookings && bookings.isEmpty
          ? const Center(child: CircularProgressIndicator())
          : _provider.parentBookingsError != null && bookings.isEmpty
          ? _buildLoadError()
          : RefreshIndicator(
              onRefresh: _reload,
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(AppSpacing.md),
                children: [
                  _HistoryHeader(
                    onRefresh: _provider.isLoadingParentBookings
                        ? null
                        : _reload,
                  ),
                  const SizedBox(height: AppSpacing.md),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        _StatusChip(
                          label: 'Semua',
                          selected: _selectedStatus == null,
                          onSelected: () =>
                              setState(() => _selectedStatus = null),
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        for (final status in BookingStatus.values) ...[
                          _StatusChip(
                            label: status.label,
                            selected: _selectedStatus == status,
                            onSelected: () =>
                                setState(() => _selectedStatus = status),
                          ),
                          if (status != BookingStatus.batal)
                            const SizedBox(width: AppSpacing.sm),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  if (_provider.parentBookingsError != null)
                    _buildInlineError(_provider.parentBookingsError!),
                  if (_provider.parentBookingsRealtimeError != null)
                    _buildInlineError(_provider.parentBookingsRealtimeError!),
                  for (final booking in reminders) ...[
                    _SessionReminderCard(booking: booking),
                    const SizedBox(height: AppSpacing.md),
                  ],
                  if (bookings.isEmpty)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: AppSpacing.xl),
                      child: Column(
                        children: [
                          Icon(Icons.event_busy_outlined, size: 48),
                          SizedBox(height: AppSpacing.md),
                          Text('Belum ada pesanan sesi.'),
                        ],
                      ),
                    ),
                  for (final booking in bookings) ...[
                    _BookingCard(
                      booking: booking,
                      isUpdating: _provider.isUpdatingBooking,
                      onCancel: () => _confirmCancellation(booking),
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
            Text(_provider.parentBookingsError!, textAlign: TextAlign.center),
            const SizedBox(height: AppSpacing.md),
            OutlinedButton.icon(
              onPressed: _provider.isLoadingParentBookings ? null : _reload,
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

class _StatusBadge extends StatelessWidget {
  const _StatusBadge({required this.status});

  final BookingStatus status;

  @override
  Widget build(BuildContext context) {
    final style = _statusStyle(status);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: style.$1,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        status.label,
        style: TextStyle(
          color: style.$2,
          fontSize: 12,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }
}

(Color, Color) _statusStyle(BookingStatus status) {
  switch (status) {
    case BookingStatus.menunggu:
      return (AppColors.warningSurface, AppColors.warning);
    case BookingStatus.diterima:
      return (AppColors.infoSurface, AppColors.primaryDark);
    case BookingStatus.selesai:
      return (AppColors.successSurface, AppColors.success);
    case BookingStatus.ditolak:
    case BookingStatus.batal:
      return (AppColors.dangerSurface, AppColors.danger);
  }
}

class _BookingDetailRow extends StatelessWidget {
  const _BookingDetailRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 16, color: AppColors.primary),
        const SizedBox(width: AppSpacing.xs),
        Text(
          '$label: ',
          style: const TextStyle(
            color: AppColors.textSecondary,
            fontWeight: FontWeight.w600,
          ),
        ),
        Expanded(
          child: Text(
            value,
            style: const TextStyle(color: AppColors.textPrimary),
          ),
        ),
      ],
    );
  }
}

class _HistoryHeader extends StatelessWidget {
  const _HistoryHeader({required this.onRefresh});

  final VoidCallback? onRefresh;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
        gradient: const LinearGradient(
          colors: [AppColors.brandBlue, AppColors.brandPurple],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Riwayat',
                  style: theme.textTheme.headlineSmall?.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Pantau perjalanan pesanan belajarmu',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: Colors.white.withValues(alpha: 0.88),
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: 'Muat ulang',
            onPressed: onRefresh,
            style: IconButton.styleFrom(
              backgroundColor: Colors.white.withValues(alpha: 0.18),
              foregroundColor: Colors.white,
            ),
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
    );
  }
}

class _StatusChip extends StatelessWidget {
  const _StatusChip({
    required this.label,
    required this.selected,
    required this.onSelected,
  });

  final String label;
  final bool selected;
  final VoidCallback onSelected;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      onSelected: (_) => onSelected(),
      selectedColor: AppColors.infoSurface,
      backgroundColor: AppColors.surface,
      side: BorderSide(
        color: selected ? AppColors.primaryLight : AppColors.cardBorder,
      ),
      labelStyle: theme.textTheme.labelMedium?.copyWith(
        color: selected ? AppColors.primary : AppColors.textSecondary,
        fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
      ),
    );
  }
}

class _SessionReminderCard extends StatelessWidget {
  const _SessionReminderCard({required this.booking});

  final Booking booking;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final localizations = MaterialLocalizations.of(context);
    final date = booking.scheduledAt;
    final dateLabel =
        '${date.day.toString().padLeft(2, '0')}/'
        '${date.month.toString().padLeft(2, '0')}/${date.year}';
    final timeLabel = localizations.formatTimeOfDay(
      TimeOfDay.fromDateTime(date),
    );

    return AppCard(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: AppColors.warningSurface,
              borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
            ),
            child: const Icon(
              Icons.notifications_active_outlined,
              color: AppColors.warning,
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Pengingat sesi', style: theme.textTheme.titleSmall),
                Text(
                  'Sesi ${booking.subject} dimulai pada $dateLabel pukul $timeLabel.',
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _BookingCard extends StatelessWidget {
  const _BookingCard({
    required this.booking,
    required this.isUpdating,
    required this.onCancel,
  });

  final Booking booking;
  final bool isUpdating;
  final VoidCallback onCancel;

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
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: AppColors.infoSurface,
                  borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
                ),
                child: const Icon(
                  Icons.person_outline,
                  color: AppColors.primary,
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(
                  booking.subject,
                  style: theme.textTheme.titleMedium?.copyWith(
                    color: AppColors.textPrimary,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              _StatusBadge(status: booking.status),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          _BookingDetailRow(
            icon: Icons.calendar_month_outlined,
            label: 'Tanggal',
            value: dateLabel,
          ),
          const SizedBox(height: AppSpacing.xs),
          _BookingDetailRow(
            icon: Icons.schedule_outlined,
            label: 'Waktu',
            value: '$startTime–$endTime',
          ),
          if (booking.notes != null && booking.notes!.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.sm),
            Text('Catatan: ${booking.notes}'),
          ],
          if (booking.status == BookingStatus.menunggu) ...[
            const SizedBox(height: AppSpacing.sm),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton.icon(
                onPressed: isUpdating ? null : onCancel,
                icon: const Icon(Icons.close),
                label: const Text('Batalkan'),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
