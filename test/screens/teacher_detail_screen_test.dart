import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:luminusa/models/teacher.dart';
import 'package:luminusa/models/teacher_review.dart';
import 'package:luminusa/repositories/review_repository.dart';
import 'package:luminusa/repositories/teacher_detail_repository.dart';
import 'package:luminusa/screens/teacher_detail/teacher_detail_screen.dart';

void main() {
  const teacher = Teacher(
    id: 'teacher-1',
    fullName: 'Ayu Pengajar',
    subjects: <String>['Matematika', 'IPA'],
    bio: 'Sabar mendampingi belajar.',
    hourlyRate: 50000,
    locationName: 'Singaraja',
  );

  testWidgets('detail screen shows teacher profile, rating, and reviews', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: TeacherDetailScreen(
          teacher: teacher,
          repository: _FakeTeacherDetailRepository(
            summary: const TeacherRatingSummary(
              averageRating: 4.5,
              reviewCount: 2,
            ),
            reviews: <TeacherReview>[
              TeacherReview(
                rating: 5,
                comment: 'Penjelasannya mudah dimengerti.',
                createdAt: DateTime(2026, 12, 17),
              ),
            ],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Ayu Pengajar'), findsOneWidget);
    expect(find.text('Mata pelajaran: Matematika, IPA'), findsOneWidget);
    expect(find.text('Tarif: Rp 50.000 per jam'), findsOneWidget);
    expect(find.text('Sabar mendampingi belajar.'), findsOneWidget);
    expect(find.text('4.5'), findsOneWidget);
    expect(find.text('(2 ulasan)'), findsOneWidget);
    expect(find.text('Penjelasannya mudah dimengerti.'), findsOneWidget);
    expect(find.text('Pesan sesi'), findsOneWidget);
  });

  testWidgets('detail screen explains when booking form is not available', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: TeacherDetailScreen(
          teacher: teacher,
          repository: _FakeTeacherDetailRepository(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Pesan sesi'));
    await tester.pump();

    expect(find.text('Form pemesanan belum tersedia.'), findsOneWidget);
  });

  testWidgets('detail screen invokes onBook callback when provided', (
    tester,
  ) async {
    var booked = false;
    await tester.pumpWidget(
      MaterialApp(
        home: TeacherDetailScreen(
          teacher: teacher,
          repository: _FakeTeacherDetailRepository(),
          onBook: () => booked = true,
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Pesan sesi'));
    await tester.pump();

    expect(booked, isTrue);
  });

  testWidgets('detail screen shows an empty reviews state', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: TeacherDetailScreen(
          teacher: teacher,
          repository: _FakeTeacherDetailRepository(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Belum ada ulasan'), findsOneWidget);
  });

  testWidgets(
    'review form is available only for reviewable completed sessions',
    (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: TeacherDetailScreen(
            teacher: teacher,
            repository: _FakeTeacherDetailRepository(),
            reviewRepository: _FakeReviewRepository(
              bookings: <ReviewableBooking>[
                ReviewableBooking(
                  id: 'booking-1',
                  subject: 'Matematika',
                  scheduledAt: DateTime(2026, 12, 17),
                ),
              ],
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.scrollUntilVisible(
        find.text('Beri ulasan'),
        300,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Beri ulasan'), findsOneWidget);
      await tester.tap(find.text('Beri ulasan'));
      await tester.pumpAndSettle();

      expect(find.text('Sesi selesai'), findsOneWidget);
      expect(find.text('Matematika · 17/12/2026'), findsOneWidget);
      expect(find.text('Komentar (opsional)'), findsOneWidget);
    },
  );

  testWidgets('review form requires a rating before submission', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: TeacherDetailScreen(
          teacher: teacher,
          repository: _FakeTeacherDetailRepository(),
          reviewRepository: _FakeReviewRepository(
            bookings: <ReviewableBooking>[
              ReviewableBooking(
                id: 'booking-1',
                subject: 'Matematika',
                scheduledAt: DateTime(2026, 12, 17),
              ),
            ],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Beri ulasan'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text('Beri ulasan'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Kirim ulasan'));
    await tester.pumpAndSettle();

    expect(find.text('Pilih rating terlebih dahulu.'), findsOneWidget);
  });

  testWidgets('review form is hidden when there is no completed session', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: TeacherDetailScreen(
          teacher: teacher,
          repository: _FakeTeacherDetailRepository(),
          reviewRepository: _FakeReviewRepository(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Belum ada ulasan'),
      300,
      scrollable: find.byType(Scrollable).first,
    );

    expect(find.text('Beri ulasan'), findsNothing);
  });

  testWidgets('sending a review refreshes the rating summary and review list', (
    tester,
  ) async {
    final detailRepository = _FakeTeacherDetailRepository();
    final reviewRepository = _FakeReviewRepository(
      bookings: <ReviewableBooking>[
        ReviewableBooking(
          id: 'booking-1',
          subject: 'Matematika',
          scheduledAt: DateTime(2026, 12, 17),
        ),
      ],
      onSubmit: (bookingId, rating, comment) {
        expect(bookingId, 'booking-1');
        detailRepository.summary = TeacherRatingSummary(
          averageRating: rating.toDouble(),
          reviewCount: 1,
        );
        detailRepository.reviews = <TeacherReview>[
          TeacherReview(
            rating: rating,
            comment: comment,
            createdAt: DateTime(2026, 12, 18),
          ),
        ];
      },
    );

    await tester.pumpWidget(
      MaterialApp(
        home: TeacherDetailScreen(
          teacher: teacher,
          repository: detailRepository,
          reviewRepository: reviewRepository,
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Beri ulasan'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text('Beri ulasan'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('5 bintang'));
    await tester.enterText(
      find.widgetWithText(TextField, 'Komentar (opsional)'),
      'Materi dijelaskan dengan baik.',
    );
    await tester.tap(find.text('Kirim ulasan'));
    await tester.pumpAndSettle();

    expect(reviewRepository.submittedRating, 5);
    expect(reviewRepository.submittedComment, 'Materi dijelaskan dengan baik.');
    expect(find.text('Ulasan berhasil dikirim.'), findsOneWidget);
    expect(find.text('5.0'), findsOneWidget);
    expect(find.text('Materi dijelaskan dengan baik.'), findsOneWidget);
  });
}

class _FakeTeacherDetailRepository extends TeacherDetailRepository {
  _FakeTeacherDetailRepository({
    this.summary = const TeacherRatingSummary(),
    this.reviews = const <TeacherReview>[],
  });

  TeacherRatingSummary summary;
  List<TeacherReview> reviews;

  @override
  Future<TeacherRatingSummary> fetchRatingSummary(String teacherId) async =>
      summary;

  @override
  Future<List<TeacherReview>> fetchReviews(String teacherId) async => reviews;
}

class _FakeReviewRepository extends ReviewRepository {
  _FakeReviewRepository({
    this.bookings = const <ReviewableBooking>[],
    this.onSubmit,
  });

  final List<ReviewableBooking> bookings;
  final void Function(String bookingId, int rating, String? comment)? onSubmit;
  int? submittedRating;
  String? submittedComment;

  @override
  Future<List<ReviewableBooking>> fetchReviewableBookings(
    String teacherId,
  ) async => bookings;

  @override
  Future<void> submitReview({
    required String teacherId,
    required String bookingId,
    required int rating,
    String? comment,
  }) async {
    submittedRating = rating;
    submittedComment = comment?.trim();
    onSubmit?.call(bookingId, rating, comment);
  }
}
