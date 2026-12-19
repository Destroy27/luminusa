import 'package:flutter/foundation.dart';

import '../models/app_failure.dart';
import '../models/practice_assignment.dart';
import '../models/question.dart';
import '../repositories/practice_assignment_repository.dart';
import '../repositories/question_repository.dart';

class TeacherPracticeProvider extends ChangeNotifier {
  TeacherPracticeProvider({
    required this.teacherId,
    QuestionRepository? questionRepository,
    PracticeAssignmentRepository? assignmentRepository,
  }) : _questionRepository = questionRepository ?? QuestionRepository(),
       _assignmentRepository =
           assignmentRepository ?? PracticeAssignmentRepository();

  final String teacherId;
  final QuestionRepository _questionRepository;
  final PracticeAssignmentRepository _assignmentRepository;

  List<Question> questions = const [];
  List<PracticeRecipient> recipients = const [];
  List<PracticeAssignmentSummary> assignments = const [];
  Set<String> assignedQuestionIds = const {};
  bool isLoading = false;
  bool isSaving = false;
  String? errorMessage;
  String? noticeMessage;

  Future<void> load() async {
    if (isLoading) return;
    isLoading = true;
    errorMessage = null;
    notifyListeners();
    try {
      questions = await _questionRepository.fetchForTeacher(teacherId);
      recipients = await _assignmentRepository.fetchTeacherRecipients();
      assignedQuestionIds = await _assignmentRepository
          .fetchAssignedQuestionIds();
      assignments = await _assignmentRepository.fetchTeacherAssignments();
    } on AppFailure catch (failure) {
      errorMessage = failure.message;
    } catch (error) {
      debugPrint('TeacherPracticeProvider: gagal memuat data ($error)');
      errorMessage =
          'Data latihan gagal dimuat. Periksa koneksi lalu coba lagi.';
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> saveQuestion({
    String? questionId,
    required String subject,
    required int gradeLevel,
    required String prompt,
    required List<String> options,
    required int correctOptionIndex,
    String? explanation,
  }) async {
    if (isSaving) return false;
    if (questionId != null && assignedQuestionIds.contains(questionId)) {
      errorMessage = 'Soal yang sudah ditugaskan tidak dapat diubah.';
      notifyListeners();
      return false;
    }
    _beginSave();
    try {
      if (questionId == null) {
        final question = await _questionRepository.createForTeacher(
          teacherId: teacherId,
          subject: subject,
          gradeLevel: gradeLevel,
          prompt: prompt,
          options: options,
          correctOptionIndex: correctOptionIndex,
          explanation: explanation,
        );
        questions = [question, ...questions];
        noticeMessage = 'Soal berhasil ditambahkan.';
      } else {
        final question = await _questionRepository.updateForTeacher(
          questionId: questionId,
          teacherId: teacherId,
          subject: subject,
          gradeLevel: gradeLevel,
          prompt: prompt,
          options: options,
          correctOptionIndex: correctOptionIndex,
          explanation: explanation,
        );
        questions = questions
            .map((item) => item.id == questionId ? question : item)
            .toList(growable: false);
        noticeMessage = 'Perubahan soal berhasil disimpan.';
      }
      return true;
    } catch (error) {
      _setFailure(error, 'Soal gagal disimpan. Coba lagi.');
      return false;
    } finally {
      _endSave();
    }
  }

  Future<bool> deleteQuestion(String questionId) async {
    if (isSaving) return false;
    if (assignedQuestionIds.contains(questionId)) {
      errorMessage = 'Soal yang sudah ditugaskan tidak dapat dihapus.';
      notifyListeners();
      return false;
    }
    _beginSave();
    try {
      await _questionRepository.deleteForTeacher(
        questionId: questionId,
        teacherId: teacherId,
      );
      questions = questions
          .where((question) => question.id != questionId)
          .toList(growable: false);
      noticeMessage = 'Soal berhasil dihapus.';
      return true;
    } catch (error) {
      _setFailure(error, 'Soal gagal dihapus. Coba lagi.');
      return false;
    } finally {
      _endSave();
    }
  }

  Future<bool> createAssignment({
    required String bookingId,
    required String title,
    required List<String> questionIds,
  }) async {
    if (isSaving) return false;
    _beginSave();
    try {
      final assignmentId = await _assignmentRepository.createAssignment(
        bookingId: bookingId,
        title: title,
        questionIds: questionIds,
      );
      assignedQuestionIds = {...assignedQuestionIds, ...questionIds};
      final recipient = recipients.firstWhere(
        (item) => item.bookingId == bookingId,
      );
      final firstQuestion = questions.firstWhere(
        (item) => item.id == questionIds.first,
      );
      assignments = [
        PracticeAssignmentSummary(
          id: assignmentId,
          title: title.trim(),
          subject: firstQuestion.subject,
          gradeLevel: firstQuestion.gradeLevel,
          counterpartName: recipient.parentName,
          createdAt: DateTime.now(),
          attemptCount: 0,
        ),
        ...assignments,
      ];
      noticeMessage = 'Latihan berhasil dikirim kepada orang tua.';
      return true;
    } catch (error) {
      _setFailure(error, 'Latihan gagal dikirim. Coba lagi.');
      return false;
    } finally {
      _endSave();
    }
  }

  void clearMessages() {
    if (errorMessage == null && noticeMessage == null) return;
    errorMessage = null;
    noticeMessage = null;
    notifyListeners();
  }

  void _beginSave() {
    isSaving = true;
    errorMessage = null;
    noticeMessage = null;
    notifyListeners();
  }

  void _endSave() {
    isSaving = false;
    notifyListeners();
  }

  void _setFailure(Object error, String fallback) {
    if (error is AppFailure) {
      errorMessage = error.message;
    } else {
      debugPrint('TeacherPracticeProvider: operasi gagal ($error)');
      errorMessage = fallback;
    }
  }
}
