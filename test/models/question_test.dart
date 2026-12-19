import 'package:flutter_test/flutter_test.dart';
import 'package:luminusa/models/question.dart';

void main() {
  test('memetakan soal dari baris database', () {
    final question = Question.fromMap(_questionRow());

    expect(question.id, '12');
    expect(question.subject, 'Matematika');
    expect(question.gradeLevel, 4);
    expect(question.prompt, 'Berapakah hasil 2 + 2?');
    expect(question.options, ['3', '4', '5', '6']);
    expect(question.correctOptionIndex, 1);
    expect(question.explanation, 'Dua ditambah dua sama dengan empat.');
  });

  test('mendukung ID UUID dari skema soal lama', () {
    final row = _questionRow()..['id'] = '8d332b79-a1a6-42de-9f7c-e52229d1cda8';

    expect(Question.fromMap(row).id, '8d332b79-a1a6-42de-9f7c-e52229d1cda8');
  });

  test('menolak indeks jawaban benar di luar pilihan yang tersedia', () {
    expect(
      () => Question.fromMap(_questionRow()..['correct_option_index'] = 5),
      throwsRangeError,
    );
  });

  test('menolak format pilihan yang bukan daftar teks', () {
    expect(
      () => Question.fromMap(_questionRow()..['options'] = '["A", "B"]'),
      throwsFormatException,
    );
  });
}

Map<String, dynamic> _questionRow() {
  return {
    'id': 12,
    'subject': 'Matematika',
    'grade_level': 4,
    'prompt': 'Berapakah hasil 2 + 2?',
    'options': ['3', '4', '5', '6'],
    'correct_option_index': 1,
    'explanation': 'Dua ditambah dua sama dengan empat.',
  };
}
