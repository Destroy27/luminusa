import 'package:flutter/foundation.dart';

import '../models/app_failure.dart';
import '../models/question.dart';
import '../repositories/question_repository.dart';

class PracticeProvider extends ChangeNotifier {
  PracticeProvider({QuestionRepository? questionRepository})
    : _questionRepository = questionRepository ?? QuestionRepository();

  final QuestionRepository _questionRepository;

  List<Question> questions = const [];
  List<Question> _selectedQuestions = const [];
  String? selectedSubject;
  bool isLoading = false;
  bool isComplete = false;
  String? errorMessage;
  int currentIndex = 0;
  int score = 0;
  int? selectedOptionIndex;

  List<String> get subjects {
    final result =
        questions.map((question) => question.subject).toSet().toList()..sort();
    return List<String>.unmodifiable(result);
  }

  Question? get currentQuestion => currentIndex < _selectedQuestions.length
      ? _selectedQuestions[currentIndex]
      : null;

  int get totalQuestions => _selectedQuestions.length;

  bool get hasAnswered => selectedOptionIndex != null;

  bool get isLastQuestion =>
      _selectedQuestions.isNotEmpty &&
      currentIndex == _selectedQuestions.length - 1;

  int get scorePercentage =>
      totalQuestions == 0 ? 0 : (score * 100 / totalQuestions).round();

  Future<void> loadQuestions() async {
    if (isLoading) return;

    isLoading = true;
    errorMessage = null;
    notifyListeners();

    try {
      questions = List<Question>.unmodifiable(
        await _questionRepository.fetchPublished(),
      );
    } on AppFailure catch (failure) {
      questions = const [];
      errorMessage = failure.message;
    } catch (error) {
      debugPrint('PracticeProvider: gagal memuat soal ($error)');
      questions = const [];
      errorMessage = 'Soal gagal dimuat. Periksa koneksi lalu coba lagi.';
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  bool selectSubject(String subject) {
    final selected = questions
        .where((question) => question.subject == subject)
        .toList(growable: false);
    if (selected.isEmpty) return false;

    selectedSubject = subject;
    _selectedQuestions = selected;
    currentIndex = 0;
    score = 0;
    selectedOptionIndex = null;
    isComplete = false;
    errorMessage = null;
    notifyListeners();
    return true;
  }

  bool answerQuestion(int optionIndex) {
    final question = currentQuestion;
    if (question == null ||
        isComplete ||
        hasAnswered ||
        optionIndex < 0 ||
        optionIndex >= question.options.length) {
      return false;
    }

    selectedOptionIndex = optionIndex;
    if (optionIndex == question.correctOptionIndex) score++;
    notifyListeners();
    return true;
  }

  bool nextQuestion() {
    if (!hasAnswered || isComplete || currentQuestion == null) return false;

    if (isLastQuestion) {
      isComplete = true;
    } else {
      currentIndex++;
      selectedOptionIndex = null;
    }
    notifyListeners();
    return true;
  }

  void restartSubject() {
    final subject = selectedSubject;
    if (subject != null) selectSubject(subject);
  }

  void returnToSubjects() {
    selectedSubject = null;
    _selectedQuestions = const [];
    currentIndex = 0;
    score = 0;
    selectedOptionIndex = null;
    isComplete = false;
    errorMessage = null;
    notifyListeners();
  }
}
