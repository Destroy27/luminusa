import 'package:flutter/foundation.dart';

import '../models/app_failure.dart';
import '../models/teacher_review.dart';
import '../repositories/review_repository.dart';
import '../repositories/teacher_detail_repository.dart';

class TeacherDetailProvider extends ChangeNotifier {
  TeacherDetailProvider({
    required this.teacherId,
    TeacherDetailRepository? repository,
    ReviewRepository? reviewRepository,
  }) : _repository = repository ?? TeacherDetailRepository(),
       _reviewRepository = reviewRepository ?? ReviewRepository();

  final String teacherId;
  final TeacherDetailRepository _repository;
  final ReviewRepository _reviewRepository;

  TeacherRatingSummary _ratingSummary = const TeacherRatingSummary();
  List<TeacherReview> _reviews = const <TeacherReview>[];
  List<ReviewableBooking> _reviewableBookings = const <ReviewableBooking>[];
  bool _isLoading = true;
  String? _errorMessage;
  String? _reviewEligibilityErrorMessage;
  String? _reviewSubmissionErrorMessage;
  bool _isSubmittingReview = false;

  TeacherRatingSummary get ratingSummary => _ratingSummary;
  List<TeacherReview> get reviews => _reviews;
  List<ReviewableBooking> get reviewableBookings => _reviewableBookings;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  String? get reviewEligibilityErrorMessage => _reviewEligibilityErrorMessage;
  String? get reviewSubmissionErrorMessage => _reviewSubmissionErrorMessage;
  bool get isSubmittingReview => _isSubmittingReview;

  Future<void> load() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final results = await Future.wait<Object>([
        _repository.fetchRatingSummary(teacherId),
        _repository.fetchReviews(teacherId),
      ]);
      _ratingSummary = results[0] as TeacherRatingSummary;
      _reviews = results[1] as List<TeacherReview>;
    } catch (error) {
      _errorMessage = error is AppFailure
          ? error.message
          : 'Rating dan ulasan gagal dimuat. Periksa koneksi lalu coba lagi.';
    } finally {
      _isLoading = false;
      notifyListeners();
    }

    try {
      _reviewableBookings = await _reviewRepository.fetchReviewableBookings(
        teacherId,
      );
      _reviewEligibilityErrorMessage = null;
    } catch (error) {
      _reviewEligibilityErrorMessage = error is AppFailure ? error.message : 'Sesi yang dapat diulas gagal dimuat. Periksa koneksi lalu coba lagi.';
    }
    notifyListeners();
  }

  Future<bool> submitReview({
    required String bookingId,
    required int rating,
    String? comment,
  }) async {
    if (_isSubmittingReview) return false;

    _isSubmittingReview = true;
    _reviewSubmissionErrorMessage = null;
    notifyListeners();

    try {
      await _reviewRepository.submitReview(
        teacherId: teacherId,
        bookingId: bookingId,
        rating: rating,
        comment: comment,
      );
      await load();
      return true;
    } catch (error) {
      _reviewSubmissionErrorMessage = error is AppFailure
          ? error.message
          : 'Ulasan gagal dikirim. Periksa koneksi lalu coba lagi.';
      return false;
    } finally {
      _isSubmittingReview = false;
      notifyListeners();
    }
  }
}
