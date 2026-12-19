import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/teacher_review.dart';
import '../../providers/teacher_reviews_provider.dart';
import '../../repositories/teacher_detail_repository.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_spacing.dart';
import '../../widgets/app_card.dart';
import '../../widgets/state_views.dart';

class TeacherReviewsScreen extends StatelessWidget {
  const TeacherReviewsScreen({
    super.key,
    required this.teacherId,
    this.repository,
  });

  final String teacherId;
  final TeacherDetailRepository? repository;

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider<TeacherReviewsProvider>(
      create: (_) =>
          TeacherReviewsProvider(teacherId: teacherId, repository: repository)
            ..load(),
      child: const _TeacherReviewsView(),
    );
  }
}

class _TeacherReviewsView extends StatelessWidget {
  const _TeacherReviewsView();

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<TeacherReviewsProvider>();

    return Scaffold(
      appBar: AppBar(title: const Text('Ulasan orang tua')),
      body: SafeArea(
        child: provider.isLoading
            ? const LoadingView(message: 'Memuat ulasan...')
            : provider.errorMessage != null
            ? ErrorStateView(
                message: provider.errorMessage!,
                onRetry: provider.load,
              )
            : RefreshIndicator(
                onRefresh: provider.load,
                child: _reviewsList(context, provider),
              ),
      ),
    );
  }

  Widget _reviewsList(BuildContext context, TeacherReviewsProvider provider) {
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(AppSpacing.md),
      children: [
        _RatingSummaryCard(summary: provider.ratingSummary),
        const SizedBox(height: AppSpacing.lg),
        Text('Ulasan terbaru', style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: AppSpacing.sm),
        if (provider.reviews.isEmpty)
          const EmptyStateView(
            title: 'Belum ada ulasan',
            message: 'Ulasan dari orang tua akan tampil setelah sesi selesai.',
            icon: Icons.rate_review_outlined,
          )
        else
          for (final review in provider.reviews) ...[
            _ReviewCard(review: review),
            const SizedBox(height: AppSpacing.sm),
          ],
      ],
    );
  }
}

class _RatingSummaryCard extends StatelessWidget {
  const _RatingSummaryCard({required this.summary});

  final TeacherRatingSummary summary;

  @override
  Widget build(BuildContext context) {
    final rating = summary.averageRating;
    final ratingLabel = rating.toStringAsFixed(1).replaceFirst('.', ',');

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Ringkasan penilaian',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: AppSpacing.sm),
          Row(
            children: [
              Text(
                ratingLabel,
                style: Theme.of(context).textTheme.headlineMedium,
              ),
              const SizedBox(width: AppSpacing.sm),
              const Icon(Icons.star, color: AppColors.star),
              const SizedBox(width: AppSpacing.xs),
              Text('dari ${summary.reviewCount} ulasan'),
            ],
          ),
        ],
      ),
    );
  }
}

class _ReviewCard extends StatelessWidget {
  const _ReviewCard({required this.review});

  final TeacherReview review;

  @override
  Widget build(BuildContext context) {
    final date = review.createdAt?.toLocal();

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.star, color: AppColors.star),
              const SizedBox(width: AppSpacing.xs),
              Text('${review.rating} dari 5'),
              const Spacer(),
              if (date != null)
                Text(
                  '${date.day.toString().padLeft(2, '0')}/'
                  '${date.month.toString().padLeft(2, '0')}/${date.year}',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(review.comment ?? 'Orang tua tidak menambahkan komentar.'),
        ],
      ),
    );
  }
}
