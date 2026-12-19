import 'dart:async';

import 'package:flutter/material.dart';

import '../../models/question.dart';
import '../../providers/practice_provider.dart';
import '../../routes/app_routes.dart';
import '../../repositories/question_repository.dart';
import '../../theme/app_spacing.dart';
import '../../widgets/app_card.dart';
import '../../widgets/app_button.dart';

class PracticeScreen extends StatefulWidget {
  const PracticeScreen({super.key, this.parentId, this.questionRepository});

  final String? parentId;
  final QuestionRepository? questionRepository;

  @override
  State<PracticeScreen> createState() => _PracticeScreenState();
}

class _PracticeScreenState extends State<PracticeScreen> {
  late final PracticeProvider _provider = PracticeProvider(
    questionRepository: widget.questionRepository,
  );

  @override
  void initState() {
    super.initState();
    _provider.addListener(_handleProviderChange);
    unawaited(_provider.loadQuestions());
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
      appBar: AppBar(title: const Text('Bank soal & latihan')),
      body: _provider.isLoading && _provider.questions.isEmpty
          ? const Center(child: CircularProgressIndicator())
          : _provider.errorMessage != null && _provider.questions.isEmpty
          ? _buildError()
          : _provider.questions.isEmpty
          ? _buildEmptyState()
          : _provider.selectedSubject == null
          ? _buildSubjects()
          : _provider.isComplete
          ? _buildResult()
          : _buildQuestion(),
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
              onPressed: _provider.isLoading ? null : _provider.loadQuestions,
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
            Icon(Icons.quiz_outlined, size: 48),
            SizedBox(height: AppSpacing.md),
            Text(
              'Belum ada soal yang tersedia. Coba lagi nanti.',
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSubjects() {
    return ListView(
      padding: const EdgeInsets.all(AppSpacing.md),
      children: [
        if (widget.parentId != null) ...[
          OutlinedButton.icon(
            onPressed: () => Navigator.of(context).pushNamed(
              AppRoutes.parentPracticeAssignments,
              arguments: widget.parentId,
            ),
            icon: const Icon(Icons.assignment_outlined),
            label: const Text('Latihan dari pengajar'),
          ),
          const SizedBox(height: AppSpacing.md),
        ],
        Text(
          'Pilih mata pelajaran',
          style: Theme.of(context).textTheme.titleLarge,
        ),
        const SizedBox(height: AppSpacing.sm),
        for (final subject in _provider.subjects) ...[
          AppCard(
            padding: EdgeInsets.zero,
            onTap: () => _provider.selectSubject(subject),
            child: ListTile(
              leading: const CircleAvatar(
                child: Icon(Icons.menu_book_outlined),
              ),
              title: Text(subject),
              subtitle: Text(
                '${_provider.questions.where((question) => question.subject == subject).length} soal',
              ),
              trailing: const Icon(Icons.chevron_right),
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
        ],
      ],
    );
  }

  Widget _buildQuestion() {
    final question = _provider.currentQuestion;
    if (question == null) return _buildEmptyState();

    final theme = Theme.of(context);
    return ListView(
      padding: const EdgeInsets.all(AppSpacing.md),
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(_provider.selectedSubject!),
            Text(
              'Soal ${_provider.currentIndex + 1} dari ${_provider.totalQuestions}',
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
        LinearProgressIndicator(
          value: (_provider.currentIndex + 1) / _provider.totalQuestions,
        ),
        const SizedBox(height: AppSpacing.lg),
        AppCard(
          child: Text(question.prompt, style: theme.textTheme.titleLarge),
        ),
        const SizedBox(height: AppSpacing.md),
        for (var index = 0; index < question.options.length; index++) ...[
          _buildOption(question, index),
          const SizedBox(height: AppSpacing.sm),
        ],
        if (_provider.hasAnswered) ...[
          const SizedBox(height: AppSpacing.sm),
          _buildAnswerFeedback(question),
          const SizedBox(height: AppSpacing.md),
        ],
        AppPrimaryButton(
          label: _provider.isLastQuestion ? 'Lihat skor' : 'Soal berikutnya',
          icon: Icons.arrow_forward,
          onPressed: _provider.hasAnswered
              ? () => _provider.nextQuestion()
              : null,
        ),
        TextButton(
          onPressed: _provider.returnToSubjects,
          child: const Text('Pilih mapel lain'),
        ),
      ],
    );
  }

  Widget _buildOption(Question question, int index) {
    final theme = Theme.of(context);
    final hasAnswered = _provider.hasAnswered;
    final isCorrect = index == question.correctOptionIndex;
    final isSelected = index == _provider.selectedOptionIndex;
    final color = !hasAnswered
        ? theme.colorScheme.outline
        : isCorrect
        ? theme.colorScheme.primary
        : isSelected
        ? theme.colorScheme.error
        : theme.colorScheme.outline;
    final icon = !hasAnswered
        ? null
        : isCorrect
        ? Icons.check_circle_outline
        : isSelected
        ? Icons.cancel_outlined
        : null;

    return SizedBox(
      width: double.infinity,
      child: OutlinedButton(
        onPressed: hasAnswered ? null : () => _provider.answerQuestion(index),
        style: OutlinedButton.styleFrom(
          alignment: Alignment.centerLeft,
          padding: const EdgeInsets.all(AppSpacing.md),
          side: BorderSide(color: color),
          disabledForegroundColor: color,
        ),
        child: Row(
          children: [
            Expanded(child: Text(question.options[index])),
            if (icon != null) Icon(icon, color: color),
          ],
        ),
      ),
    );
  }

  Widget _buildAnswerFeedback(Question question) {
    final isCorrect =
        _provider.selectedOptionIndex == question.correctOptionIndex;
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(isCorrect ? 'Jawaban benar!' : 'Jawaban belum tepat.'),
          if (!isCorrect) ...[
            const SizedBox(height: AppSpacing.xs),
            Text(
              'Jawaban yang benar: ${question.options[question.correctOptionIndex]}',
            ),
          ],
          if (question.explanation != null &&
              question.explanation!.trim().isNotEmpty) ...[
            const SizedBox(height: AppSpacing.sm),
            Text(question.explanation!),
          ],
        ],
      ),
    );
  }

  Widget _buildResult() {
    final theme = Theme.of(context);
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
                color: theme.colorScheme.primary,
              ),
              const SizedBox(height: AppSpacing.md),
              Text('Latihan selesai', style: theme.textTheme.titleLarge),
              const SizedBox(height: AppSpacing.sm),
              Text(
                'Skor akhir: ${_provider.score} dari ${_provider.totalQuestions}',
                style: theme.textTheme.titleMedium,
                textAlign: TextAlign.center,
              ),
              Text('${_provider.scorePercentage}%'),
              const SizedBox(height: AppSpacing.lg),
              AppPrimaryButton(
                label: 'Coba lagi',
                icon: Icons.replay,
                onPressed: _provider.restartSubject,
              ),
              const SizedBox(height: AppSpacing.sm),
              OutlinedButton(
                onPressed: _provider.returnToSubjects,
                child: const Text('Pilih mapel lain'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
