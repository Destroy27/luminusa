import 'package:flutter/foundation.dart';

import '../models/app_failure.dart';
import '../models/assigned_practice.dart';
import '../models/practice_assignment.dart';
import '../repositories/practice_assignment_repository.dart';

class ParentPracticeProvider extends ChangeNotifier {
  ParentPracticeProvider({
    required this.parentId,
    PracticeAssignmentRepository? repository,
  }) : _repository = repository ?? PracticeAssignmentRepository();

  final String parentId;
  final PracticeAssignmentRepository _repository;

  List<PracticeAssignmentSummary> assignments = const [];
  AssignedPractice? currentPractice;
  PracticeAttemptResult? result;
  final Map<String, int> selectedAnswers = {};
  int currentIndex = 0;
  bool isLoading = false;
  bool isLoadingPractice = false;
  bool isSubmitting = false;
  String? errorMessage;

  AssignedPracticeQuestion? get currentQuestion {
    final practice = currentPractice;
    if (practice == null ||
        currentIndex < 0 ||
        currentIndex >= practice.questions.length) {
      return null;
    }
    return practice.questions[currentIndex];
  }

  bool get isLastQuestion =>
      currentPractice != null &&
      currentIndex == currentPractice!.questions.length - 1;

  Future<void> load() async {
    if (isLoading) return;
    isLoading = true;
    errorMessage = null;
    notifyListeners();
    try {
      assignments = await _repository.fetchParentAssignments();
    } on AppFailure catch (failure) {
      errorMessage = failure.message;
    } catch (error) {
      debugPrint('ParentPracticeProvider: gagal memuat tugas ($error)');
      errorMessage =
          'Tugas latihan gagal dimuat. Periksa koneksi lalu coba lagi.';
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> startAssignment(String assignmentId) async {
    if (isLoadingPractice) return false;
    isLoadingPractice = true;
    errorMessage = null;
    notifyListeners();
    try {
      currentPractice = await _repository.fetchAssignedPractice(assignmentId);
      selectedAnswers.clear();
      currentIndex = 0;
      result = null;
      return true;
    } catch (error) {
      _setFailure(error, 'Latihan gagal dibuka. Coba lagi.');
      return false;
    } finally {
      isLoadingPractice = false;
      notifyListeners();
    }
  }

  bool selectAnswer(int optionIndex) {
    final question = currentQuestion;
    if (question == null ||
        isSubmitting ||
        optionIndex < 0 ||
        optionIndex >= question.options.length) {
      return false;
    }
    selectedAnswers[question.id] = optionIndex;
    notifyListeners();
    return true;
  }

  Future<bool> nextQuestion() async {
    final question = currentQuestion;
    final practice = currentPractice;
    if (question == null ||
        practice == null ||
        !selectedAnswers.containsKey(question.id) ||
        isSubmitting) {
      return false;
    }
    if (!isLastQuestion) {
      currentIndex++;
      notifyListeners();
      return true;
    }

    isSubmitting = true;
    errorMessage = null;
    notifyListeners();
    try {
      final submittedResult = await _repository.submitAttempt(
        assignmentId: practice.id,
        answers: [
          for (final item in practice.questions)
            {
              'question_id': item.id,
              'selected_option_index': selectedAnswers[item.id]!,
            },
        ],
      );
      result = submittedResult;
      assignments = assignments
          .map(
            (assignment) => assignment.id == practice.id
                ? PracticeAssignmentSummary(
                    id: assignment.id,
                    title: assignment.title,
                    subject: assignment.subject,
                    gradeLevel: assignment.gradeLevel,
                    counterpartName: assignment.counterpartName,
                    createdAt: assignment.createdAt,
                    attemptCount: assignment.attemptCount + 1,
                    latestScore: submittedResult.score,
                    latestTotal: submittedResult.totalQuestions,
                    bestScore:
                        assignment.bestScore == null ||
                            submittedResult.score > assignment.bestScore!
                        ? submittedResult.score
                        : assignment.bestScore,
                  )
                : assignment,
          )
          .toList(growable: false);
      return true;
    } catch (error) {
      _setFailure(error, 'Hasil latihan gagal disimpan. Coba kirim lagi.');
      return false;
    } finally {
      isSubmitting = false;
      notifyListeners();
    }
  }

  void backToAssignments() {
    currentPractice = null;
    result = null;
    selectedAnswers.clear();
    currentIndex = 0;
    errorMessage = null;
    notifyListeners();
  }

  Future<bool> retryCurrentAssignment() {
    final assignmentId = currentPractice?.id;
    if (assignmentId == null) return Future.value(false);
    return startAssignment(assignmentId);
  }

  void _setFailure(Object error, String fallback) {
    if (error is AppFailure) {
      errorMessage = error.message;
    } else {
      debugPrint('ParentPracticeProvider: operasi gagal ($error)');
      errorMessage = fallback;
    }
  }
}
