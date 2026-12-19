import 'package:flutter_test/flutter_test.dart';
import 'package:luminusa/models/practice_assignment.dart';
import 'package:luminusa/models/question.dart';
import 'package:luminusa/providers/teacher_practice_provider.dart';
import 'package:luminusa/repositories/practice_assignment_repository.dart';
import 'package:luminusa/repositories/question_repository.dart';

void main() {
  test('soal yang sudah ditugaskan tidak dapat diedit atau dihapus', () async {
    final questionRepository = _MemoryQuestionRepository([
      _question('assigned', 'Matematika'),
    ]);
    final assignmentRepository = _MemoryAssignmentRepository()
      ..assignedIds = {'assigned'};
    final provider = TeacherPracticeProvider(
      teacherId: 'teacher-1',
      questionRepository: questionRepository,
      assignmentRepository: assignmentRepository,
    );
    addTearDown(provider.dispose);

    await provider.load();

    expect(
      await provider.saveQuestion(
        questionId: 'assigned',
        subject: 'Matematika',
        gradeLevel: 4,
        prompt: 'Pertanyaan baru?',
        options: const ['A', 'B', 'C', 'D'],
        correctOptionIndex: 0,
      ),
      isFalse,
    );
    expect(await provider.deleteQuestion('assigned'), isFalse);
    expect(questionRepository.questions.single.prompt, 'Soal assigned');
  });

  test('mengirim soal terpilih dan menampilkan tugas baru', () async {
    final assignmentRepository = _MemoryAssignmentRepository();
    final provider = TeacherPracticeProvider(
      teacherId: 'teacher-1',
      questionRepository: _MemoryQuestionRepository([
        _question('question-1', 'Matematika'),
      ]),
      assignmentRepository: assignmentRepository,
    );
    addTearDown(provider.dispose);

    await provider.load();
    expect(
      await provider.createAssignment(
        bookingId: 'booking-1',
        title: 'Latihan pecahan',
        questionIds: const ['question-1'],
      ),
      isTrue,
    );

    expect(assignmentRepository.createdQuestionIds, ['question-1']);
    expect(provider.assignedQuestionIds, contains('question-1'));
    expect(provider.assignments.single.title, 'Latihan pecahan');
  });
}

Question _question(String id, String subject) => Question(
  id: id,
  subject: subject,
  gradeLevel: 4,
  prompt: 'Soal $id',
  options: const ['A', 'B', 'C', 'D'],
  correctOptionIndex: 1,
);

class _MemoryQuestionRepository extends QuestionRepository {
  _MemoryQuestionRepository(this.questions);

  final List<Question> questions;

  @override
  Future<List<Question>> fetchForTeacher(String teacherId) async => questions;
}

class _MemoryAssignmentRepository extends PracticeAssignmentRepository {
  Set<String> assignedIds = {};
  List<String> createdQuestionIds = [];

  @override
  Future<List<PracticeRecipient>> fetchTeacherRecipients() async => [
    PracticeRecipient(
      bookingId: 'booking-1',
      parentId: 'parent-1',
      parentName: 'Orang Tua',
      subject: 'Matematika',
      scheduledAt: DateTime(2026),
    ),
  ];

  @override
  Future<Set<String>> fetchAssignedQuestionIds() async => assignedIds;

  @override
  Future<List<PracticeAssignmentSummary>> fetchTeacherAssignments() async =>
      const [];

  @override
  Future<String> createAssignment({
    required String bookingId,
    required String title,
    required List<String> questionIds,
  }) async {
    createdQuestionIds = questionIds;
    return 'assignment-1';
  }
}
