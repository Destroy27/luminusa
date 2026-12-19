import 'dart:async';

import 'package:flutter/material.dart';

import '../../models/report.dart';
import '../../providers/report_provider.dart';
import '../../repositories/report_repository.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_spacing.dart';
import '../../widgets/app_card.dart';

class ParentReportListScreen extends StatefulWidget {
  const ParentReportListScreen({
    super.key,
    required this.parentId,
    this.reportRepository,
  });

  final String parentId;
  final ReportRepository? reportRepository;

  @override
  State<ParentReportListScreen> createState() => _ParentReportListScreenState();
}

class _ParentReportListScreenState extends State<ParentReportListScreen> {
  late final ParentReportProvider _provider = ParentReportProvider(
    parentId: widget.parentId,
    reportRepository: widget.reportRepository,
  );

  @override
  void initState() {
    super.initState();
    _provider.addListener(_handleProviderChange);
    unawaited(_provider.loadReports());
  }

  void _handleProviderChange() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _provider
      ..removeListener(_handleProviderChange)
      ..dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: _provider.isLoading && _provider.reports.isEmpty
          ? const Center(child: CircularProgressIndicator())
          : _provider.errorMessage != null && _provider.reports.isEmpty
          ? _buildError()
          : _provider.reports.isEmpty
          ? _buildEmptyState()
          : _buildReports(),
    );
  }

  Widget _buildError() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(_provider.errorMessage!, textAlign: TextAlign.center),
            const SizedBox(height: AppSpacing.md),
            OutlinedButton.icon(
              onPressed: _provider.isLoading ? null : _provider.loadReports,
              icon: const Icon(Icons.refresh),
              label: const Text('Coba lagi'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return const Center(
      child: Padding(
        padding: EdgeInsets.all(AppSpacing.lg),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.assignment_outlined, size: 48),
            SizedBox(height: AppSpacing.md),
            Text(
              'Belum ada laporan belajar dari pengajar.',
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildReports() {
    final latest = _provider.reports.first;
    return RefreshIndicator(
      onRefresh: _provider.loadReports,
      child: ListView.separated(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(AppSpacing.md),
        itemCount: _provider.reports.length + 1,
        separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.sm),
        itemBuilder: (context, index) {
          if (index == 0) {
            return _ReportHeader(
              reportCount: _provider.reports.length,
              latestDate: _formatDate(latest.createdAt),
            );
          }

          final report = _provider.reports[index - 1];
          return AppCard(
            padding: const EdgeInsets.all(AppSpacing.md),
            onTap: () => _openReport(report),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: AppColors.infoSurface,
                    borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
                  ),
                  child: const Icon(
                    Icons.menu_book_outlined,
                    color: AppColors.primary,
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        report.material,
                        style: Theme.of(context).textTheme.titleMedium
                            ?.copyWith(
                              color: AppColors.textPrimary,
                              fontWeight: FontWeight.w800,
                            ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        _formatDate(report.createdAt),
                        style: Theme.of(context).textTheme.bodySmall
                            ?.copyWith(color: AppColors.textSecondary),
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      Row(
                        children: [
                          Expanded(
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(999),
                              child: LinearProgressIndicator(
                                value: report.understandingLevel / 5,
                                minHeight: 7,
                                backgroundColor: AppColors.cardBorder,
                                valueColor: const AlwaysStoppedAnimation<Color>(
                                  AppColors.primaryLight,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: AppSpacing.sm),
                          Text(
                            '${report.understandingLevel}/5',
                            style: Theme.of(context).textTheme.labelMedium
                                ?.copyWith(
                                  color: AppColors.primaryDark,
                                  fontWeight: FontWeight.w800,
                                ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 4),
                const Icon(Icons.chevron_right, color: AppColors.textSecondary),
              ],
            ),
          );
        },
      ),
    );
  }

  Future<void> _openReport(Report report) {
    return Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ParentReportDetailScreen(report: report),
      ),
    );
  }
}

class _ReportHeader extends StatelessWidget {
  const _ReportHeader({required this.reportCount, required this.latestDate});

  final int reportCount;
  final String latestDate;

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
                  'Laporan',
                  style: theme.textTheme.headlineSmall?.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '$reportCount laporan · terakhir $latestDate',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: Colors.white.withValues(alpha: 0.88),
                  ),
                ),
              ],
            ),
          ),
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.18),
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.assessment_outlined, color: Colors.white),
          ),
        ],
      ),
    );
  }
}

class ParentReportDetailScreen extends StatelessWidget {
  const ParentReportDetailScreen({super.key, required this.report});

  final Report report;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.md),
        children: [
          Container(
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
            child: Text(
              'Detail laporan',
              style: Theme.of(context).textTheme.headlineSmall
                  ?.copyWith(color: Colors.white, fontWeight: FontWeight.w800),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Tanggal laporan',
                  style: Theme.of(context).textTheme.titleSmall,
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(_formatDate(report.createdAt)),
                const SizedBox(height: AppSpacing.md),
                Text(
                  'Materi yang dipelajari',
                  style: Theme.of(context).textTheme.titleSmall,
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(report.material),
                const SizedBox(height: AppSpacing.md),
                Text(
                  'Tingkat pemahaman',
                  style: Theme.of(context).textTheme.titleSmall,
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  '${report.understandingLevel} dari 5 · '
                  '${_understandingLabel(report.understandingLevel)}',
                ),
                if (report.notes != null &&
                    report.notes!.trim().isNotEmpty) ...[
                  const SizedBox(height: AppSpacing.md),
                  Text(
                    'Catatan dari pengajar',
                    style: Theme.of(context).textTheme.titleSmall,
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(report.notes!),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

String _formatDate(DateTime? date) {
  if (date == null) return 'Tanggal tidak tersedia';
  final localDate = date.toLocal();
  return '${localDate.day.toString().padLeft(2, '0')}/'
      '${localDate.month.toString().padLeft(2, '0')}/${localDate.year}';
}

String _understandingLabel(int level) {
  return switch (level) {
    1 => 'Perlu bimbingan',
    2 => 'Mulai memahami',
    3 => 'Cukup memahami',
    4 => 'Memahami dengan baik',
    5 => 'Sangat memahami',
    _ => '',
  };
}
