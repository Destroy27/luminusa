class AssignedPractice {
  const AssignedPractice({
    required this.id,
    required this.title,
    required this.subject,
    required this.gradeLevel,
    required this.questions,
  });

  final String id;
  final String title;
  final String subject;
  final int gradeLevel;
  final List<AssignedPracticeQuestion> questions;

  factory AssignedPractice.fromMap(Map<String, dynamic> map) {
    final rawQuestions = map['questions'];
    if (rawQuestions is! List) {
      throw const FormatException('Daftar soal latihan tidak valid.');
    }

    return AssignedPractice(
      id: map['id'] as String,
      title: map['title'] as String,
      subject: map['subject'] as String,
      gradeLevel: _intValue(map['grade_level']),
      questions: List<AssignedPracticeQuestion>.unmodifiable(
        rawQuestions.map((question) {
          if (question is! Map) {
            throw const FormatException('Soal latihan tidak valid.');
          }
          return AssignedPracticeQuestion.fromMap(
            Map<String, dynamic>.from(question),
          );
        }),
      ),
    );
  }
}

class AssignedPracticeQuestion {
  const AssignedPracticeQuestion({
    required this.id,
    required this.prompt,
    required this.options,
  });

  final String id;
  final String prompt;
  final List<String> options;

  factory AssignedPracticeQuestion.fromMap(Map<String, dynamic> map) {
    final rawOptions = map['options'];
    if (rawOptions is! List || rawOptions.any((option) => option is! String)) {
      throw const FormatException('Pilihan jawaban soal tidak valid.');
    }
    return AssignedPracticeQuestion(
      id: map['id'] as String,
      prompt: map['prompt'] as String,
      options: List<String>.unmodifiable(rawOptions.cast<String>()),
    );
  }
}

class PracticeAttemptResult {
  const PracticeAttemptResult({
    required this.id,
    required this.score,
    required this.totalQuestions,
    required this.submittedAt,
  });

  final String id;
  final int score;
  final int totalQuestions;
  final DateTime submittedAt;

  int get percentage =>
      totalQuestions == 0 ? 0 : (score * 100 / totalQuestions).round();

  factory PracticeAttemptResult.fromMap(Map<String, dynamic> map) {
    return PracticeAttemptResult(
      id: map['id'] as String,
      score: _intValue(map['score']),
      totalQuestions: _intValue(map['total_questions']),
      submittedAt: DateTime.parse(map['submitted_at'] as String).toLocal(),
    );
  }
}

int _intValue(Object? value) {
  if (value is int) return value;
  if (value is num) return value.toInt();
  throw const FormatException('Nilai hasil latihan tidak valid.');
}
