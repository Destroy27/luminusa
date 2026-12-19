import 'package:flutter/foundation.dart';

import '../models/app_failure.dart';
import '../models/teacher_review.dart';
import '../repositories/teacher_detail_repository.dart';

class TeacherReviewsProvider extends ChangeNotifier {
  TeacherReviewsProvider({
    required this.teacherId,
    TeacherDetailRepository? repository,
  }) : _repository = repository ?? TeacherDetailRepository();

  final String teacherId;
  final TeacherDetailRepository _repository;

  TeacherRatingSummary _ratingSummary = const TeacherRatingSummary();
  List<TeacherReview> _reviews = const <TeacherReview>[];
  bool _isLoading = true;
  String? _errorMessage;

  TeacherRatingSummary get ratingSummary => _ratingSummary;
  List<TeacherReview> get reviews => _reviews;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  Future<void> load() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _ratingSummary = await _repository.fetchRatingSummary(teacherId);
      _reviews = await _repository.fetchReviews(teacherId);
    } catch (error) {
      _errorMessage = error is AppFailure
          ? error.message
          : 'Ulasan gagal dimuat. Periksa koneksi lalu coba lagi.';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }
}
