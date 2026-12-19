import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:luminusa/models/question.dart';
import 'package:luminusa/repositories/question_repository.dart';
import 'package:luminusa/routes/app_routes.dart';
import 'package:luminusa/screens/practice/practice_screen.dart';

void main() {
  testWidgets('memilih mapel, menjawab soal, dan menampilkan skor akhir', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: PracticeScreen(
          questionRepository: _MemoryQuestionRepository([
            _question(
              id: 'question-1',
              subject: 'Matematika',
              prompt: 'Berapakah 2 + 2?',
              options: ['3', '4'],
              correctOptionIndex: 1,
            ),
            _question(
              id: 'question-2',
              subject: 'Matematika',
              prompt: 'Berapakah 5 + 3?',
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
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Pilih mata pelajaran'), findsOneWidget);
    expect(find.text('Matematika'), findsOneWidget);
    expect(find.text('IPA'), findsOneWidget);

    await tester.tap(find.text('Matematika'));
    await tester.pumpAndSettle();
    expect(find.text('Berapakah 2 + 2?'), findsOneWidget);

    await tester.tap(find.text('3'));
    await tester.pumpAndSettle();
    expect(find.text('Jawaban belum tepat.'), findsOneWidget);
    expect(find.text('Jawaban yang benar: 4'), findsOneWidget);

    await tester.tap(find.text('Soal berikutnya'));
    await tester.pumpAndSettle();
    expect(find.text('Berapakah 5 + 3?'), findsOneWidget);

    await tester.tap(find.text('8'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Lihat skor'));
    await tester.pumpAndSettle();

    expect(find.text('Latihan selesai'), findsOneWidget);
    expect(find.text('Skor akhir: 1 dari 2'), findsOneWidget);
    expect(find.text('50%'), findsOneWidget);

    await tester.tap(find.text('Coba lagi'));
    await tester.pumpAndSettle();
    expect(find.text('Berapakah 2 + 2?'), findsOneWidget);
  });

  testWidgets('menampilkan status kosong jika belum ada soal terbit', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: PracticeScreen(
          questionRepository: _MemoryQuestionRepository(const []),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(
      find.text('Belum ada soal yang tersedia. Coba lagi nanti.'),
      findsOneWidget,
    );
  });

  testWidgets('parent dapat membuka daftar latihan dari pengajar', (
    tester,
  ) async {
    String? openedRoute;
    Object? openedArguments;
    await tester.pumpWidget(
      MaterialApp(
        home: PracticeScreen(
          parentId: 'parent-1',
          questionRepository: _MemoryQuestionRepository([
            _question(
              id: 'question-1',
              subject: 'Matematika',
              prompt: '2 + 2?',
              options: ['3', '4'],
              correctOptionIndex: 1,
            ),
          ]),
        ),
        onGenerateRoute: (settings) {
          openedRoute = settings.name;
          openedArguments = settings.arguments;
          return MaterialPageRoute<void>(
            builder: (_) => const Scaffold(
              body: Center(child: Text('Daftar latihan pengajar')),
            ),
          );
        },
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Latihan dari pengajar'));
    await tester.pumpAndSettle();

    expect(openedRoute, AppRoutes.parentPracticeAssignments);
    expect(openedArguments, 'parent-1');
    expect(find.text('Daftar latihan pengajar'), findsOneWidget);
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
