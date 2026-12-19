import 'dart:async';

import 'package:flutter/material.dart';

import '../../models/report.dart';
import '../../providers/report_provider.dart';
import '../../repositories/report_repository.dart';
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
      appBar: AppBar(title: const Text('Laporan belajar')),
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
    return ListView.separated(
      padding: const EdgeInsets.all(AppSpacing.md),
      itemCount: _provider.reports.length,
      separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.sm),
      itemBuilder: (context, index) {
        final report = _provider.reports[index];
        return AppCard(
          padding: EdgeInsets.zero,
          onTap: () => _openReport(report),
          child: ListTile(
            leading: const CircleAvatar(child: Icon(Icons.menu_book_outlined)),
            title: Text(report.material),
            subtitle: Text(
              '${_formatDate(report.createdAt)}\n'
              'Tingkat pemahaman: ${report.understandingLevel} dari 5',
            ),
            isThreeLine: true,
            trailing: const Icon(Icons.chevron_right),
          ),
        );
      },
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

class ParentReportDetailScreen extends StatelessWidget {
  const ParentReportDetailScreen({super.key, required this.report});

  final Report report;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Detail laporan')),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.md),
        children: [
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
