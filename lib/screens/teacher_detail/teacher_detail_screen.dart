import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/teacher.dart';
import '../../models/teacher_review.dart';
import '../../providers/teacher_detail_provider.dart';
import '../../repositories/review_repository.dart';
import '../../repositories/teacher_detail_repository.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_spacing.dart';
import '../../widgets/app_card.dart';
import '../../widgets/state_views.dart';

class TeacherDetailScreen extends StatelessWidget {
  const TeacherDetailScreen({
    super.key,
    required this.teacher,
    this.repository,
    this.reviewRepository,
    this.onBook,
  });

  final Teacher teacher;
  final TeacherDetailRepository? repository;
  final ReviewRepository? reviewRepository;
  final VoidCallback? onBook;

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider<TeacherDetailProvider>(
      create: (_) => TeacherDetailProvider(
        teacherId: teacher.id,
        repository: repository,
        reviewRepository: reviewRepository,
      )..load(),
      child: _TeacherDetailView(teacher: teacher, onBook: onBook),
    );
  }
}

class _TeacherDetailView extends StatelessWidget {
  const _TeacherDetailView({required this.teacher, this.onBook});

  final Teacher teacher;
  final VoidCallback? onBook;

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<TeacherDetailProvider>();
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Detail pengajar')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(AppSpacing.md),
          children: [
            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      CircleAvatar(
                        radius: 28,
                        backgroundColor: AppColors.infoSurface,
                        foregroundColor: AppColors.primaryDark,
                        child: Text(_initial(teacher.fullName)),
                      ),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(
                        child: Text(
                          teacher.fullName.isEmpty
                              ? 'Pengajar'
                              : teacher.fullName,
                          style: theme.textTheme.titleLarge,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.md),
                  _RatingRow(
                    summary: provider.ratingSummary,
                    isLoading: provider.isLoading,
                  ),
                  const SizedBox(height: AppSpacing.md),
                  _DetailLine(
                    icon: Icons.menu_book_outlined,
                    label: 'Mata pelajaran',
                    value: teacher.subjects.isEmpty
                        ? 'Belum dicantumkan'
                        : teacher.subjects.join(', '),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  _DetailLine(
                    icon: Icons.payments_outlined,
                    label: 'Tarif',
                    value: teacher.hourlyRate == null
                        ? 'Hubungi untuk informasi tarif'
                        : 'Rp ${_formatRate(teacher.hourlyRate!)} per jam',
                  ),
                  if (teacher.locationName != null) ...[
                    const SizedBox(height: AppSpacing.sm),
                    _DetailLine(
                      icon: Icons.location_on_outlined,
                      label: 'Lokasi',
                      value: teacher.locationName!,
                    ),
                  ],
                  if (teacher.bio != null && teacher.bio!.isNotEmpty) ...[
                    const SizedBox(height: AppSpacing.md),
                    Text('Tentang pengajar', style: theme.textTheme.titleSmall),
                    const SizedBox(height: AppSpacing.xs),
                    Text(teacher.bio!),
                  ],
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            Text('Ulasan', style: theme.textTheme.titleMedium),
            const SizedBox(height: AppSpacing.sm),
            if (provider.isLoading)
              const LoadingView(message: 'Memuat ulasan...')
            else if (provider.errorMessage != null)
              ErrorStateView(
                message: provider.errorMessage!,
                onRetry: provider.load,
              )
            else if (provider.reviews.isEmpty)
              const EmptyStateView(
                title: 'Belum ada ulasan',
                message: 'Ulasan akan tampil setelah sesi belajar selesai.',
                icon: Icons.rate_review_outlined,
              )
            else
              for (final review in provider.reviews) ...[
                _ReviewTile(review: review),
                const SizedBox(height: AppSpacing.sm),
              ],
            if (provider.reviewEligibilityErrorMessage != null) ...[
              const SizedBox(height: AppSpacing.sm),
              Text(
                provider.reviewEligibilityErrorMessage!,
                style: theme.textTheme.bodySmall,
              ),
              TextButton(
                onPressed: provider.load,
                child: const Text('Coba muat sesi ulasan lagi'),
              ),
            ] else if (provider.reviewableBookings.isNotEmpty) ...[
              const SizedBox(height: AppSpacing.sm),
              OutlinedButton.icon(
                onPressed: () => _showReviewForm(context, provider),
                icon: const Icon(Icons.rate_review_outlined),
                label: const Text('Beri ulasan'),
              ),
            ],
          ],
        ),
      ),
      bottomNavigationBar: SafeArea(
        minimum: const EdgeInsets.all(AppSpacing.md),
        child: SizedBox(
          height: 48,
          child: FilledButton.icon(
            onPressed: onBook ?? () => _showBookingUnavailable(context),
            icon: const Icon(Icons.event_available_outlined),
            label: const Text('Pesan sesi'),
          ),
        ),
      ),
    );
  }

  void _showBookingUnavailable(BuildContext context) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        const SnackBar(content: Text('Form pemesanan belum tersedia.')),
      );
  }

  Future<void> _showReviewForm(
    BuildContext context,
    TeacherDetailProvider provider,
  ) async {
    final submitted = await showDialog<bool>(
      context: context,
      builder: (_) => _ReviewFormDialog(
        bookings: provider.reviewableBookings,
        submissionError: () => provider.reviewSubmissionErrorMessage,
        onSubmit: provider.submitReview,
      ),
    );
    if (submitted == true && context.mounted) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(content: Text('Ulasan berhasil dikirim.')),
        );
    }
  }

  String _initial(String value) {
    final name = value.trim();
    return name.isEmpty ? '?' : name[0].toUpperCase();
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

class _ReviewFormDialog extends StatefulWidget {
  const _ReviewFormDialog({
    required this.bookings,
    required this.submissionError,
    required this.onSubmit,
  });

  final List<ReviewableBooking> bookings;
  final String? Function() submissionError;
  final Future<bool> Function({
    required String bookingId,
    required int rating,
    String? comment,
  })
  onSubmit;

  @override
  State<_ReviewFormDialog> createState() => _ReviewFormDialogState();
}

class _ReviewFormDialogState extends State<_ReviewFormDialog> {
  late String _bookingId;
  final TextEditingController _commentController = TextEditingController();
  int _rating = 0;
  String? _errorMessage;
  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    _bookingId = widget.bookings.first.id;
  }

  @override
  void dispose() {
    _commentController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Beri ulasan'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            DropdownButtonFormField<String>(
              initialValue: _bookingId,
              decoration: const InputDecoration(labelText: 'Sesi selesai'),
              items: [
                for (final booking in widget.bookings)
                  DropdownMenuItem(
                    value: booking.id,
                    child: Text(
                      '${booking.subject} · ${_formatBookingDate(booking.scheduledAt)}',
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
              ],
              onChanged: _isSubmitting
                  ? null
                  : (value) {
                      if (value != null) setState(() => _bookingId = value);
                    },
            ),
            const SizedBox(height: AppSpacing.md),
            const Text('Penilaian'),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                for (var value = 1; value <= 5; value++)
                  IconButton(
                    tooltip: '$value bintang',
                    onPressed: _isSubmitting
                        ? null
                        : () => setState(() => _rating = value),
                    icon: Icon(
                      value <= _rating ? Icons.star : Icons.star_border,
                      color: AppColors.star,
                    ),
                  ),
              ],
            ),
            TextField(
              controller: _commentController,
              enabled: !_isSubmitting,
              maxLines: 3,
              decoration: const InputDecoration(
                labelText: 'Komentar (opsional)',
                alignLabelWithHint: true,
              ),
            ),
            if (_errorMessage != null || widget.submissionError() != null) ...[
              const SizedBox(height: AppSpacing.sm),
              Text(
                _errorMessage ?? widget.submissionError()!,
                style: Theme.of(context).textTheme.bodySmall
                    ?.copyWith(color: Theme.of(context).colorScheme.error),
              ),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _isSubmitting
              ? null
              : () => Navigator.of(context).pop(false),
          child: const Text('Batal'),
        ),
        FilledButton(
          onPressed: _isSubmitting ? null : _submit,
          child: Text(_isSubmitting ? 'Mengirim...' : 'Kirim ulasan'),
        ),
      ],
    );
  }

  Future<void> _submit() async {
    if (_rating == 0) {
      setState(() => _errorMessage = 'Pilih rating terlebih dahulu.');
      return;
    }
    setState(() {
      _isSubmitting = true;
      _errorMessage = null;
    });

    final submitted = await widget.onSubmit(
      bookingId: _bookingId,
      rating: _rating,
      comment: _commentController.text,
    );
    if (!mounted) return;
    if (submitted) {
      Navigator.of(context).pop(true);
    } else {
      setState(() {
        _isSubmitting = false;
        _errorMessage = widget.submissionError() ?? 'Ulasan gagal dikirim.';
      });
    }
  }

  String _formatBookingDate(DateTime value) {
    final date = value.toLocal();
    return '${date.day.toString().padLeft(2, '0')}/'
        '${date.month.toString().padLeft(2, '0')}/'
        '${date.year}';
  }
}

class _RatingRow extends StatelessWidget {
  const _RatingRow({required this.summary, required this.isLoading});

  final TeacherRatingSummary summary;
  final bool isLoading;

  @override
  Widget build(BuildContext context) {
    if (isLoading) {
      return const SizedBox(
        height: 24,
        width: 120,
        child: LinearProgressIndicator(),
      );
    }
    return Row(
      children: [
        const Icon(Icons.star, color: AppColors.star, size: 20),
        const SizedBox(width: AppSpacing.xs),
        Text(summary.averageRating.toStringAsFixed(1)),
        const SizedBox(width: AppSpacing.sm),
        Text('(${summary.reviewCount} ulasan)'),
      ],
    );
  }
}

class _DetailLine extends StatelessWidget {
  const _DetailLine({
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
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 20, color: AppColors.primary),
        const SizedBox(width: AppSpacing.sm),
        Expanded(child: Text('$label: $value')),
      ],
    );
  }
}

class _ReviewTile extends StatelessWidget {
  const _ReviewTile({required this.review});

  final TeacherReview review;

  @override
  Widget build(BuildContext context) {
    final createdAt = review.createdAt;
    final date = createdAt == null
        ? null
        : '${createdAt.day.toString().padLeft(2, '0')}/'
              '${createdAt.month.toString().padLeft(2, '0')}/'
              '${createdAt.year}';

    return AppCard(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.star, color: AppColors.star, size: 18),
              const SizedBox(width: AppSpacing.xs),
              Text('${review.rating}/5'),
              const Spacer(),
              if (date != null)
                Text(date, style: Theme.of(context).textTheme.bodySmall),
            ],
          ),
          if (review.comment != null) ...[
            const SizedBox(height: AppSpacing.sm),
            Text(review.comment!),
          ],
        ],
      ),
    );
  }
}
