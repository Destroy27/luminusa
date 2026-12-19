import 'package:flutter_test/flutter_test.dart';
import 'package:luminusa/models/question.dart';
import 'package:luminusa/providers/practice_provider.dart';
import 'package:luminusa/repositories/question_repository.dart';

void main() {
  test('menghitung skor sekali per jawaban dan menuntaskan latihan', () async {
    final provider = PracticeProvider(
      questionRepository: _MemoryQuestionRepository([
        _question(
          id: 'question-1',
          subject: 'Matematika',
          prompt: '2 + 2?',
          options: ['3', '4'],
          correctOptionIndex: 1,
        ),
        _question(
          id: 'question-2',
          subject: 'Matematika',
          prompt: '5 + 3?',
          options: ['8', '7'],
          correctOptionIndex: 0,
        ),
        _question(
          id: 'question-3',
          subject: 'IPA',
          prompt: 'Organ untuk bernapas?',
          options: ['Paru-paru', 'Jantung'],
          correctOptionIndex: 0,
        ),
      ]),
    );
    addTearDown(provider.dispose);

    await provider.loadQuestions();
    expect(provider.subjects, ['IPA', 'Matematika']);
    expect(provider.selectSubject('Matematika'), isTrue);
    expect(provider.answerQuestion(1), isTrue);
    expect(provider.score, 1);
    expect(provider.answerQuestion(0), isFalse);
    expect(provider.score, 1);

    expect(provider.nextQuestion(), isTrue);
    expect(provider.currentQuestion?.prompt, '5 + 3?');
    expect(provider.answerQuestion(1), isTrue);
    expect(provider.nextQuestion(), isTrue);
    expect(provider.isComplete, isTrue);
    expect(provider.score, 1);
    expect(provider.scorePercentage, 50);
  });
}

Question _question({
  required String id,
  required String subject,
  required String prompt,
  required List<String> options,
  required int correctOptionIndex,
}) {
  return Question(
    id: id,
    subject: subject,
    gradeLevel: 4,
    prompt: prompt,
    options: options,
    correctOptionIndex: correctOptionIndex,
    explanation: 'Penjelasan.',
  );
}

class _MemoryQuestionRepository extends QuestionRepository {
  _MemoryQuestionRepository(this.questions);

  final List<Question> questions;

  @override
  Future<List<Question>> fetchPublished() async => questions;
}
