import 'dart:async';

import 'package:flutter/material.dart';

import '../../models/question.dart';
import '../../providers/practice_provider.dart';
import '../../routes/app_routes.dart';
import '../../repositories/question_repository.dart';
import '../../theme/app_colors.dart';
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
      backgroundColor: AppColors.background,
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
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Latihan',
                      style: Theme.of(context).textTheme.headlineSmall
                          ?.copyWith(
                            color: Colors.white,
                            fontWeight: FontWeight.w800,
                          ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Pilih mapel dan uji pemahamanmu',
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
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
                child: const Icon(Icons.school_outlined, color: Colors.white),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.md),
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
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            mainAxisSpacing: AppSpacing.sm,
            crossAxisSpacing: AppSpacing.sm,
            childAspectRatio: 1.08,
          ),
          itemCount: _provider.subjects.length,
          itemBuilder: (context, index) {
            final subject = _provider.subjects[index];
            final count = _provider.questions
                .where((question) => question.subject == subject)
                .length;
            return _SubjectPracticeCard(
              subject: subject,
              questionCount: count,
              onTap: () => _provider.selectSubject(subject),
            );
          },
        ),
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
              Container(
                width: 84,
                height: 84,
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    colors: [AppColors.brandBlue, AppColors.brandPurple],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.emoji_events_outlined,
                  size: 42,
                  color: Colors.white,
                ),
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

class _SubjectPracticeCard extends StatelessWidget {
  const _SubjectPracticeCard({
    required this.subject,
    required this.questionCount,
    required this.onTap,
  });

  final String subject;
  final int questionCount;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final icon = subject.toLowerCase().contains('matematika')
        ? Icons.calculate_outlined
        : subject.toLowerCase().contains('bahasa')
        ? Icons.language_outlined
        : subject.toLowerCase().contains('ipa')
        ? Icons.science_outlined
        : Icons.menu_book_outlined;
    final color = subject.toLowerCase().contains('matematika')
        ? const Color(0xFFEDE9FE)
        : subject.toLowerCase().contains('bahasa')
        ? const Color(0xFFFFE4E6)
        : subject.toLowerCase().contains('ipa')
        ? const Color(0xFFDBEAFE)
        : AppColors.infoSurface;
    final iconColor = subject.toLowerCase().contains('matematika')
        ? AppColors.brandPurple
        : subject.toLowerCase().contains('bahasa')
        ? const Color(0xFFE11D48)
        : subject.toLowerCase().contains('ipa')
        ? AppColors.primary
        : AppColors.primaryDark;

    return AppCard(
      padding: const EdgeInsets.all(AppSpacing.sm),
      onTap: onTap,
      child: AspectRatio(
        aspectRatio: 1,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(color: color, shape: BoxShape.circle),
              child: Icon(icon, color: iconColor),
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              subject,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: theme.textTheme.titleSmall?.copyWith(
                color: AppColors.textPrimary,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              '$questionCount soal',
              style: theme.textTheme.bodySmall?.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
