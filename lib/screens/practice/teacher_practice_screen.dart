import 'dart:async';

import 'package:flutter/material.dart';

import '../../models/practice_assignment.dart';
import '../../models/question.dart';
import '../../providers/teacher_practice_provider.dart';
import '../../repositories/practice_assignment_repository.dart';
import '../../repositories/question_repository.dart';
import '../../theme/app_spacing.dart';
import '../../widgets/app_card.dart';

class TeacherPracticeScreen extends StatefulWidget {
  const TeacherPracticeScreen({
    super.key,
    required this.teacherId,
    this.questionRepository,
    this.assignmentRepository,
  });

  final String teacherId;
  final QuestionRepository? questionRepository;
  final PracticeAssignmentRepository? assignmentRepository;

  @override
  State<TeacherPracticeScreen> createState() => _TeacherPracticeScreenState();
}

class _TeacherPracticeScreenState extends State<TeacherPracticeScreen> {
  late final TeacherPracticeProvider _provider = TeacherPracticeProvider(
    teacherId: widget.teacherId,
    questionRepository: widget.questionRepository,
    assignmentRepository: widget.assignmentRepository,
  );
  final TextEditingController _assignmentTitleController =
      TextEditingController();
  final Set<String> _selectedQuestionIds = {};
  String? _selectedBookingId;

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
    _assignmentTitleController.dispose();
    super.dispose();
  }

  void _handleProviderChange() {
    if (mounted) setState(() {});
  }

  Future<void> _reload() async {
    _selectedBookingId = null;
    _selectedQuestionIds.clear();
    await _provider.load();
  }

  Future<void> _showQuestionEditor([Question? question]) async {
    final formKey = GlobalKey<FormState>();
    final promptController = TextEditingController(text: question?.prompt);
    final explanationController = TextEditingController(
      text: question?.explanation,
    );
    final optionControllers = List.generate(
      4,
      (index) => TextEditingController(
        text: question != null && index < question.options.length
            ? question.options[index]
            : '',
      ),
    );
    final subjects = <String>{
      ..._provider.recipients.map((recipient) => recipient.subject),
      ..._provider.questions.map((item) => item.subject),
      'Matematika',
      'Bahasa Indonesia',
      'Bahasa Inggris',
      'IPA',
      'IPS',
      'Calistung',
    }.toList()..sort();
    var subject = question?.subject ?? subjects.first;
    var gradeLevel = question?.gradeLevel ?? 4;
    var correctOptionIndex = question?.correctOptionIndex ?? 0;
    String? dialogErrorMessage;

    final saved = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text(question == null ? 'Tambah soal' : 'Ubah soal'),
          content: SizedBox(
            width: 440,
            child: Form(
              key: formKey,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    DropdownButtonFormField<String>(
                      initialValue: subject,
                      decoration: const InputDecoration(
                        labelText: 'Mata pelajaran',
                      ),
                      items: [
                        for (final item in subjects)
                          DropdownMenuItem(value: item, child: Text(item)),
                      ],
                      onChanged: (value) {
                        if (value != null) {
                          setDialogState(() => subject = value);
                        }
                      },
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    DropdownButtonFormField<int>(
                      initialValue: gradeLevel,
                      decoration: const InputDecoration(labelText: 'Kelas'),
                      items: [
                        for (var grade = 1; grade <= 6; grade++)
                          DropdownMenuItem(
                            value: grade,
                            child: Text('Kelas $grade'),
                          ),
                      ],
                      onChanged: (value) {
                        if (value != null) {
                          setDialogState(() => gradeLevel = value);
                        }
                      },
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    TextFormField(
                      controller: promptController,
                      decoration: const InputDecoration(
                        labelText: 'Pertanyaan',
                        alignLabelWithHint: true,
                      ),
                      minLines: 2,
                      maxLines: 4,
                      validator: _requiredValidator,
                    ),
                    for (
                      var index = 0;
                      index < optionControllers.length;
                      index++
                    )
                      Padding(
                        padding: const EdgeInsets.only(top: AppSpacing.sm),
                        child: TextFormField(
                          controller: optionControllers[index],
                          decoration: InputDecoration(
                            labelText:
                                'Pilihan ${String.fromCharCode(65 + index)}',
                          ),
                          validator: _requiredValidator,
                        ),
                      ),
                    const SizedBox(height: AppSpacing.sm),
                    DropdownButtonFormField<int>(
                      initialValue: correctOptionIndex,
                      decoration: const InputDecoration(
                        labelText: 'Jawaban benar',
                      ),
                      items: [
                        for (
                          var index = 0;
                          index < optionControllers.length;
                          index++
                        )
                          DropdownMenuItem(
                            value: index,
                            child: Text(
                              'Pilihan ${String.fromCharCode(65 + index)}',
                            ),
                          ),
                      ],
                      onChanged: (value) {
                        if (value != null) {
                          setDialogState(() => correctOptionIndex = value);
                        }
                      },
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    TextFormField(
                      controller: explanationController,
                      decoration: const InputDecoration(
                        labelText: 'Penjelasan (opsional)',
                      ),
                      minLines: 1,
                      maxLines: 3,
                    ),
                    if (dialogErrorMessage != null) ...[
                      const SizedBox(height: AppSpacing.sm),
                      Text(
                        dialogErrorMessage!,
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.error,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('Batal'),
            ),
            FilledButton(
              onPressed: _provider.isSaving
                  ? null
                  : () async {
                      if (!(formKey.currentState?.validate() ?? false)) return;
                      final result = await _provider.saveQuestion(
                        questionId: question?.id,
                        subject: subject,
                        gradeLevel: gradeLevel,
                        prompt: promptController.text,
                        options: optionControllers
                            .map((controller) => controller.text)
                            .toList(),
                        correctOptionIndex: correctOptionIndex,
                        explanation: explanationController.text,
                      );
                      if (result && dialogContext.mounted) {
                        Navigator.of(dialogContext).pop(true);
                      } else if (dialogContext.mounted) {
                        setDialogState(() {
                          dialogErrorMessage = _provider.errorMessage;
                        });
                      }
                    },
              child: const Text('Simpan'),
            ),
          ],
        ),
      ),
    );

    for (final controller in [
      ...optionControllers,
      promptController,
      explanationController,
    ]) {
      controller.dispose();
    }
    if (saved == true && mounted) {
      _showMessage(_provider.noticeMessage);
    }
  }

  Future<void> _confirmDelete(Question question) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Hapus soal?'),
        content: const Text('Soal yang dihapus tidak dapat dikembalikan.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    final deleted = await _provider.deleteQuestion(question.id);
    if (deleted && mounted) _showMessage(_provider.noticeMessage);
  }

  Future<void> _sendAssignment() async {
    final bookingId = _selectedBookingId;
    if (bookingId == null || _selectedQuestionIds.isEmpty) return;
    final title = _assignmentTitleController.text.trim();
    if (title.isEmpty) {
      _showMessage('Isi judul latihan terlebih dahulu.');
      return;
    }
    final created = await _provider.createAssignment(
      bookingId: bookingId,
      title: title,
      questionIds: _selectedQuestionIds.toList(),
    );
    if (!created || !mounted) {
      _showMessage(_provider.errorMessage);
      return;
    }
    _selectedQuestionIds.clear();
    _assignmentTitleController.clear();
    _showMessage(_provider.noticeMessage);
  }

  void _toggleQuestion(Question question, bool selected) {
    if (selected) {
      if (_selectedQuestionIds.length >= 20) {
        _showMessage('Satu latihan dapat berisi maksimal 20 soal.');
        return;
      }
      final selectedQuestions = _provider.questions.where(
        (item) => _selectedQuestionIds.contains(item.id),
      );
      final mismatch = selectedQuestions.any(
        (item) =>
            item.subject != question.subject ||
            item.gradeLevel != question.gradeLevel,
      );
      if (mismatch) {
        _showMessage('Pilih soal dengan mapel dan kelas yang sama.');
        return;
      }
      if (_selectedBookingId != null) {
        final recipient = _provider.recipients.firstWhere(
          (item) => item.bookingId == _selectedBookingId,
        );
        if (recipient.subject != question.subject) {
          _showMessage('Mapel soal harus sama dengan mapel sesi.');
          return;
        }
      }
      _selectedQuestionIds.add(question.id);
    } else {
      _selectedQuestionIds.remove(question.id);
    }
    setState(() {});
  }

  String? _requiredValidator(String? value) =>
      value == null || value.trim().isEmpty ? 'Bagian ini wajib diisi.' : null;

  void _showMessage(String? message) {
    if (message == null || !mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Kelola latihan'),
        actions: [
          IconButton(
            tooltip: 'Muat ulang',
            onPressed: _provider.isLoading ? null : _reload,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body:
          _provider.isLoading &&
              _provider.questions.isEmpty &&
              _provider.assignments.isEmpty
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _reload,
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(AppSpacing.md),
                children: [
                  if (_provider.errorMessage != null)
                    _MessageCard(
                      message: _provider.errorMessage!,
                      isError: true,
                    ),
                  if (_provider.noticeMessage != null)
                    _MessageCard(message: _provider.noticeMessage!),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Soal saya',
                          style: theme.textTheme.titleLarge,
                        ),
                      ),
                      FilledButton.icon(
                        style: FilledButton.styleFrom(
                          minimumSize: const Size(0, 52),
                        ),
                        onPressed: _provider.isSaving
                            ? null
                            : () => _showQuestionEditor(),
                        icon: const Icon(Icons.add),
                        label: const Text('Tambah'),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  if (_provider.questions.isEmpty)
                    const _MessageCard(
                      message: 'Belum ada soal. Tambahkan soal untuk membuat latihan.',
                    ),
                  for (final question in _provider.questions) ...[
                    _QuestionCard(
                      question: question,
                      isAssigned: _provider.assignedQuestionIds.contains(
                        question.id,
                      ),
                      isSelected: _selectedQuestionIds.contains(question.id),
                      onSelected: (selected) =>
                          _toggleQuestion(question, selected),
                      onEdit: () => _showQuestionEditor(question),
                      onDelete: () => _confirmDelete(question),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                  ],
                  const SizedBox(height: AppSpacing.lg),
                  Text(
                    'Kirim latihan kepada orang tua',
                    style: theme.textTheme.titleLarge,
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  AppCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (_provider.recipients.isEmpty)
                          const Text(
                            'Belum ada sesi selesai. Latihan dapat dikirim setelah sesi selesai.',
                          )
                        else
                          DropdownButtonFormField<String>(
                            key: ValueKey(_selectedBookingId),
                            initialValue: _selectedBookingId,
                            decoration: const InputDecoration(
                              labelText: 'Penerima (sesi selesai)',
                            ),
                            items: [
                              for (final recipient in _provider.recipients)
                                DropdownMenuItem(
                                  value: recipient.bookingId,
                                  child: Text(
                                    '${recipient.parentName} · ${recipient.subject}',
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                            ],
                            onChanged: _provider.isSaving
                                ? null
                                : (value) {
                                    if (value == null) return;
                                    setState(() {
                                      _selectedBookingId = value;
                                      final recipient = _provider.recipients
                                          .firstWhere(
                                            (item) => item.bookingId == value,
                                          );
                                      _selectedQuestionIds.removeWhere((id) {
                                        for (final question
                                            in _provider.questions) {
                                          if (question.id == id) {
                                            return question.subject !=
                                                recipient.subject;
                                          }
                                        }
                                        return true;
                                      });
                                    });
                                  },
                          ),
                        const SizedBox(height: AppSpacing.sm),
                        TextField(
                          controller: _assignmentTitleController,
                          decoration: const InputDecoration(
                            labelText: 'Judul latihan',
                            hintText: 'Contoh: Latihan pecahan',
                          ),
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        Text(
                          '${_selectedQuestionIds.length} soal dipilih',
                          style: theme.textTheme.bodyMedium,
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        FilledButton.icon(
                          onPressed:
                              _provider.isSaving ||
                                  _selectedBookingId == null ||
                                  _selectedQuestionIds.isEmpty
                              ? null
                              : _sendAssignment,
                          icon: _provider.isSaving
                              ? const SizedBox.square(
                                  dimension: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                )
                              : const Icon(Icons.send_outlined),
                          label: const Text('Kirim latihan'),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  Text('Hasil pengerjaan', style: theme.textTheme.titleLarge),
                  const SizedBox(height: AppSpacing.sm),
                  if (_provider.assignments.isEmpty)
                    const _MessageCard(
                      message: 'Latihan yang dikirim dan hasilnya akan tampil di sini.',
                    ),
                  for (final assignment in _provider.assignments) ...[
                    _AssignmentResultCard(assignment: assignment),
                    const SizedBox(height: AppSpacing.sm),
                  ],
                ],
              ),
            ),
    );
  }
}

class _QuestionCard extends StatelessWidget {
  const _QuestionCard({
    required this.question,
    required this.isAssigned,
    required this.isSelected,
    required this.onSelected,
    required this.onEdit,
    required this.onDelete,
  });

  final Question question;
  final bool isAssigned;
  final bool isSelected;
  final ValueChanged<bool> onSelected;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Checkbox(
                value: isSelected,
                onChanged: question.isPublished
                    ? null
                    : (value) => onSelected(value ?? false),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(question.prompt),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      '${question.subject} · Kelas ${question.gradeLevel}'
                      '${isAssigned ? ' · Sudah ditugaskan' : ''}',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: isAssigned ? 'Soal sudah ditugaskan' : 'Ubah soal',
                onPressed: isAssigned ? null : onEdit,
                icon: const Icon(Icons.edit_outlined),
              ),
              IconButton(
                tooltip: isAssigned ? 'Soal sudah ditugaskan' : 'Hapus soal',
                onPressed: isAssigned ? null : onDelete,
                icon: const Icon(Icons.delete_outline),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _AssignmentResultCard extends StatelessWidget {
  const _AssignmentResultCard({required this.assignment});

  final PracticeAssignmentSummary assignment;

  @override
  Widget build(BuildContext context) {
    final latest = assignment.latestScore;
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            assignment.title,
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            '${assignment.counterpartName} · ${assignment.subject} · Kelas ${assignment.gradeLevel}',
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            latest == null
                ? 'Belum dikerjakan'
                : 'Skor terbaru: $latest dari ${assignment.latestTotal} '
                      '(${assignment.attemptCount} kali dikerjakan)',
          ),
          if (assignment.bestScore != null)
            Text('Skor terbaik: ${assignment.bestScore}'),
        ],
      ),
    );
  }
}

class _MessageCard extends StatelessWidget {
  const _MessageCard({required this.message, this.isError = false});

  final String message;
  final bool isError;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.md),
      child: AppCard(
        child: Text(
          message,
          style: isError
              ? TextStyle(color: Theme.of(context).colorScheme.error)
              : null,
        ),
      ),
    );
  }
}
