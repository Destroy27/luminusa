import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:luminusa/models/assigned_practice.dart';
import 'package:luminusa/models/practice_assignment.dart';
import 'package:luminusa/repositories/practice_assignment_repository.dart';
import 'package:luminusa/screens/practice/parent_practice_assignments_screen.dart';

void main() {
  testWidgets('orang tua mengerjakan tugas dan melihat skor tersimpan', (
    tester,
  ) async {
    final repository = _MemoryAssignmentRepository();
    await tester.pumpWidget(
      MaterialApp(
        home: ParentPracticeAssignmentsScreen(
          parentId: 'parent-1',
          repository: repository,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Latihan pecahan'), findsOneWidget);
    expect(find.text('Dari Pengajar'), findsOneWidget);
    await tester.tap(find.text('Mulai latihan'));
    await tester.pumpAndSettle();

    expect(find.text('Berapakah 2 + 2?'), findsOneWidget);
    await tester.tap(find.widgetWithText(ChoiceChip, '4'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Soal berikutnya'));
    await tester.pumpAndSettle();

    expect(find.text('Berapakah 5 + 3?'), findsOneWidget);
    await tester.tap(find.widgetWithText(ChoiceChip, '8'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Kirim jawaban'));
    await tester.pumpAndSettle();

    expect(find.text('Skor: 2 dari 2'), findsOneWidget);
    expect(
      find.text('Hasil latihan sudah disimpan dan dapat dilihat pengajar.'),
      findsOneWidget,
    );
    expect(repository.submittedAnswers, hasLength(2));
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
            prompt: 'Berapakah 2 + 2?',
            options: ['3', '4'],
          ),
          AssignedPracticeQuestion(
            id: 'question-2',
            prompt: 'Berapakah 5 + 3?',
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
      score: 2,
      totalQuestions: answers.length,
      submittedAt: DateTime(2026),
    );
  }
}
