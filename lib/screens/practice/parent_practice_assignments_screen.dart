import 'dart:async';

import 'package:flutter/material.dart';

import '../../models/assigned_practice.dart';
import '../../models/practice_assignment.dart';
import '../../providers/parent_practice_provider.dart';
import '../../repositories/practice_assignment_repository.dart';
import '../../theme/app_spacing.dart';
import '../../widgets/app_card.dart';
import '../../widgets/state_views.dart';

class ParentPracticeAssignmentsScreen extends StatefulWidget {
  const ParentPracticeAssignmentsScreen({
    super.key,
    required this.parentId,
    this.repository,
  });

  final String parentId;
  final PracticeAssignmentRepository? repository;

  @override
  State<ParentPracticeAssignmentsScreen> createState() =>
      _ParentPracticeAssignmentsScreenState();
}

class _ParentPracticeAssignmentsScreenState
    extends State<ParentPracticeAssignmentsScreen> {
  late final ParentPracticeProvider _provider = ParentPracticeProvider(
    parentId: widget.parentId,
    repository: widget.repository,
  );

  @override
  void initState() {
    super.initState();
    _provider.addListener(_handleProviderChange);
    unawaited(_provider.load());
  }

  @override
  void dispose() {
    _provider
      ..removeListener(_handleProviderChange)
      ..dispose();
    super.dispose();
  }

  void _handleProviderChange() {
    if (mounted) setState(() {});
  }

  Future<void> _openAssignment(PracticeAssignmentSummary assignment) async {
    await _provider.startAssignment(assignment.id);
  }

  @override
  Widget build(BuildContext context) {
    final practice = _provider.currentPractice;
    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        leading: practice == null
            ? null
            : IconButton(
                tooltip: 'Kembali ke daftar latihan',
                onPressed: _provider.backToAssignments,
                icon: const Icon(Icons.arrow_back),
              ),
        title: Text(
          practice?.title ?? 'Latihan dari pengajar',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        actions: [
          if (practice == null)
            IconButton(
              tooltip: 'Muat ulang',
              onPressed: _provider.isLoading ? null : _provider.load,
              icon: const Icon(Icons.refresh),
            ),
        ],
      ),
      body: _provider.isLoadingPractice
          ? const LoadingView(message: 'Membuka latihan...')
          : practice == null
          ? _buildAssignments()
          : _provider.result != null
          ? _buildResult(_provider.result!)
          : _buildQuestion(practice),
    );
  }

  Widget _buildAssignments() {
    final assignments = _provider.assignments;
    if (_provider.isLoading && assignments.isEmpty) {
      return const LoadingView(message: 'Memuat tugas latihan...');
    }
    if (_provider.errorMessage != null && assignments.isEmpty) {
      return ErrorStateView(
        message: _provider.errorMessage!,
        onRetry: _provider.load,
      );
    }

    return RefreshIndicator(
      onRefresh: _provider.load,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(AppSpacing.md),
        children: [
          if (_provider.errorMessage != null)
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.md),
              child: Text(
                _provider.errorMessage!,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ),
          if (assignments.isEmpty)
            const EmptyStateView(
              title: 'Belum ada latihan dari pengajar',
              message:
                  'Latihan yang diberikan pengajar akan muncul di halaman ini.',
              icon: Icons.assignment_outlined,
            ),
          for (final assignment in assignments) ...[
            _ParentAssignmentCard(
              assignment: assignment,
              onOpen: () => _openAssignment(assignment),
            ),
            const SizedBox(height: AppSpacing.md),
          ],
        ],
      ),
    );
  }

  Widget _buildQuestion(AssignedPractice practice) {
    final question = _provider.currentQuestion;
    if (question == null) {
      return const Center(child: Text('Soal latihan tidak tersedia.'));
    }
    final selected = _provider.selectedAnswers[question.id];
    return ListView(
      padding: const EdgeInsets.all(AppSpacing.md),
      children: [
        Text(
          '${practice.subject} · Kelas ${practice.gradeLevel}',
          style: Theme.of(context).textTheme.titleSmall,
        ),
        const SizedBox(height: AppSpacing.sm),
        LinearProgressIndicator(
          value: (_provider.currentIndex + 1) / practice.questions.length,
        ),
        const SizedBox(height: AppSpacing.sm),
        Text(
          'Soal ${_provider.currentIndex + 1} dari ${practice.questions.length}',
        ),
        const SizedBox(height: AppSpacing.md),
        AppCard(
          child: Text(
            question.prompt,
            style: Theme.of(context).textTheme.titleLarge,
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.sm,
          children: [
            for (var index = 0; index < question.options.length; index++)
              ChoiceChip(
                label: Text(question.options[index]),
                selected: selected == index,
                onSelected: _provider.isSubmitting
                    ? null
                    : (value) {
                        if (value) _provider.selectAnswer(index);
                      },
              ),
          ],
        ),
        if (_provider.errorMessage != null)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
            child: Text(
              _provider.errorMessage!,
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          ),
        const SizedBox(height: AppSpacing.md),
        FilledButton.icon(
          onPressed: selected == null || _provider.isSubmitting
              ? null
              : _provider.nextQuestion,
          icon: _provider.isSubmitting
              ? const SizedBox.square(
                  dimension: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Icon(Icons.arrow_forward),
          label: Text(
            _provider.isLastQuestion ? 'Kirim jawaban' : 'Soal berikutnya',
          ),
        ),
      ],
    );
  }

  Widget _buildResult(PracticeAttemptResult result) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: AppCard(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.emoji_events_outlined,
                size: 52,
                color: Theme.of(context).colorScheme.primary,
              ),
              const SizedBox(height: AppSpacing.md),
              Text(
                'Latihan selesai',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: AppSpacing.sm),
              Text('Skor: ${result.score} dari ${result.totalQuestions}'),
              Text('${result.percentage}%'),
              const SizedBox(height: AppSpacing.md),
              const Text(
                'Hasil latihan sudah disimpan dan dapat dilihat pengajar.',
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: AppSpacing.lg),
              FilledButton.icon(
                onPressed: _provider.isLoadingPractice
                    ? null
                    : _provider.retryCurrentAssignment,
                icon: const Icon(Icons.replay),
                label: const Text('Coba lagi'),
              ),
              const SizedBox(height: AppSpacing.sm),
              OutlinedButton(
                onPressed: _provider.backToAssignments,
                child: const Text('Kembali ke daftar latihan'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ParentAssignmentCard extends StatelessWidget {
  const _ParentAssignmentCard({required this.assignment, required this.onOpen});

  final PracticeAssignmentSummary assignment;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final score = assignment.latestScore;
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            assignment.title,
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: AppSpacing.xs),
          Text('${assignment.subject} · Kelas ${assignment.gradeLevel}'),
          Text('Dari ${assignment.counterpartName}'),
          const SizedBox(height: AppSpacing.xs),
          Text(
            score == null
                ? 'Belum dikerjakan'
                : 'Skor terakhir: $score dari ${assignment.latestTotal} '
                      '· ${assignment.attemptCount} kali dikerjakan',
          ),
          const SizedBox(height: AppSpacing.sm),
          Align(
            alignment: Alignment.centerRight,
            child: FilledButton.icon(
              onPressed: onOpen,
              icon: Icon(score == null ? Icons.play_arrow : Icons.replay),
              label: Text(score == null ? 'Mulai latihan' : 'Coba lagi'),
            ),
          ),
        ],
      ),
    );
  }
}
