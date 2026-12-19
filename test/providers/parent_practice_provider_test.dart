import 'package:flutter_test/flutter_test.dart';
import 'package:luminusa/models/assigned_practice.dart';
import 'package:luminusa/models/practice_assignment.dart';
import 'package:luminusa/providers/parent_practice_provider.dart';
import 'package:luminusa/repositories/practice_assignment_repository.dart';

void main() {
  test(
    'menyimpan hasil latihan dan memperbarui skor terbaru orang tua',
    () async {
      final repository = _MemoryAssignmentRepository();
      final provider = ParentPracticeProvider(
        parentId: 'parent-1',
        repository: repository,
      );
      addTearDown(provider.dispose);

      await provider.load();
      expect(provider.assignments.single.latestScore, isNull);
      expect(await provider.startAssignment('assignment-1'), isTrue);

      expect(provider.selectAnswer(1), isTrue);
      expect(await provider.nextQuestion(), isTrue);
      expect(provider.currentIndex, 1);
      expect(provider.selectAnswer(0), isTrue);
      expect(await provider.nextQuestion(), isTrue);

      expect(provider.result?.score, 1);
      expect(provider.result?.totalQuestions, 2);
      expect(provider.assignments.single.latestScore, 1);
      expect(provider.assignments.single.attemptCount, 1);
      expect(repository.submittedAnswers, [
        {'question_id': 'question-1', 'selected_option_index': 1},
        {'question_id': 'question-2', 'selected_option_index': 0},
      ]);
    },
  );

  test('tidak melanjutkan soal sebelum orang tua memilih jawaban', () async {
    final provider = ParentPracticeProvider(
      parentId: 'parent-1',
      repository: _MemoryAssignmentRepository(),
    );
    addTearDown(provider.dispose);

    await provider.startAssignment('assignment-1');
    expect(await provider.nextQuestion(), isFalse);
    expect(provider.currentIndex, 0);
  });
}

class _MemoryAssignmentRepository extends PracticeAssignmentRepository {
  List<Map<String, Object>>? submittedAnswers;

  @override
  Future<List<PracticeAssignmentSummary>> fetchParentAssignments() async => [
    PracticeAssignmentSummary(
      id: 'assignment-1',
      title: 'Latihan pecahan',
      subject: 'Matematika',
      gradeLevel: 4,
      counterpartName: 'Pengajar',
      createdAt: DateTime(2026),
      attemptCount: 0,
    ),
  ];

  @override
  Future<AssignedPractice> fetchAssignedPractice(String assignmentId) async =>
      const AssignedPractice(
        id: 'assignment-1',
        title: 'Latihan pecahan',
        subject: 'Matematika',
        gradeLevel: 4,
        questions: [
          AssignedPracticeQuestion(
            id: 'question-1',
            prompt: '2 + 2?',
            options: ['3', '4'],
          ),
          AssignedPracticeQuestion(
            id: 'question-2',
            prompt: '5 + 3?',
            options: ['8', '7'],
          ),
        ],
      );

  @override
  Future<PracticeAttemptResult> submitAttempt({
    required String assignmentId,
    required List<Map<String, Object>> answers,
  }) async {
    submittedAnswers = answers;
    return PracticeAttemptResult(
      id: 'attempt-1',
      score: 1,
      totalQuestions: answers.length,
      submittedAt: DateTime(2026),
    );
  }
}
