import 'dart:async';

import 'package:flutter/material.dart';

import '../../models/booking.dart';
import '../../providers/booking_provider.dart';
import '../../repositories/booking_repository.dart';
import '../../theme/app_spacing.dart';
import '../../widgets/app_card.dart';

/// Daftar pesanan sesi milik orang tua (T18).
class ParentBookingListScreen extends StatefulWidget {
  const ParentBookingListScreen({
    super.key,
    required this.parentId,
    this.repository,
  });

  final String parentId;
  final BookingRepository? repository;

  @override
  State<ParentBookingListScreen> createState() =>
      _ParentBookingListScreenState();
}

class _ParentBookingListScreenState extends State<ParentBookingListScreen> {
  late final BookingProvider _provider = BookingProvider(
    repository: widget.repository,
  );

  @override
  void initState() {
    super.initState();
    _provider.addListener(_handleProviderChange);
    unawaited(_provider.loadParentBookings(widget.parentId));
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
    final bookings = _provider.parentBookings;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Pesanan saya'),
        actions: [
          IconButton(
            tooltip: 'Muat ulang',
            onPressed: _provider.isLoadingParentBookings ? null : _reload,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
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
                  if (_provider.parentBookingsError != null)
                    _buildInlineError(_provider.parentBookingsError!),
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
