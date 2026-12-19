import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:luminusa/models/teacher_review.dart';
import 'package:luminusa/models/user_profile.dart';
import 'package:luminusa/models/user_role.dart';
import 'package:luminusa/providers/auth_provider.dart';
import 'package:luminusa/repositories/auth_repository.dart';
import 'package:luminusa/repositories/teacher_detail_repository.dart';
import 'package:luminusa/routes/app_router.dart';
import 'package:luminusa/screens/home/home_screen.dart';
import 'package:luminusa/screens/reviews/teacher_reviews_screen.dart';
import 'package:luminusa/services/app_config.dart';
import 'package:provider/provider.dart';

const _testConfig = AppConfig(
  supabaseUrl: '',
  supabaseAnonKey: '',
  envFileLoaded: true,
);

void main() {
  testWidgets('menampilkan ringkasan rating dan ulasan terbaru', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: TeacherReviewsScreen(
          teacherId: 'teacher-1',
          repository: _FakeTeacherDetailRepository(
            summary: const TeacherRatingSummary(
              averageRating: 4.5,
              reviewCount: 2,
            ),
            reviews: [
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

    expect(find.text('Ringkasan penilaian'), findsOneWidget);
    expect(find.text('4,5'), findsOneWidget);
    expect(find.text('dari 2 ulasan'), findsOneWidget);
    expect(find.text('Penjelasannya mudah dimengerti.'), findsOneWidget);
    expect(find.text('17/12/2026'), findsOneWidget);
  });

  testWidgets('menampilkan keadaan kosong saat pengajar belum punya ulasan', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: TeacherReviewsScreen(
          teacherId: 'teacher-1',
          repository: _FakeTeacherDetailRepository(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Belum ada ulasan'), findsOneWidget);
    expect(
      find.text('Ulasan dari orang tua akan tampil setelah sesi selesai.'),
      findsOneWidget,
    );
  });

  testWidgets('menu ulasan di dashboard membuka ulasan akun pengajar aktif', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(360, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final authProvider = AuthProvider(
      repository: _FakeAuthRepository(
        const UserProfile(
          id: 'teacher-1',
          email: 'teacher@example.com',
          fullName: 'Pengajar',
          role: UserRole.pengajar,
        ),
      ),
      config: _testConfig,
    );
    addTearDown(authProvider.dispose);
    await authProvider.restoreSession();

    await tester.pumpWidget(
      ChangeNotifierProvider<AuthProvider>.value(
        value: authProvider,
        child: MaterialApp(
          onGenerateRoute: AppRouter.onGenerateRoute,
          home: const HomeScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Segera'), findsNothing);
    await tester.ensureVisible(find.text('Ulasan orang tua'));
    await tester.tap(find.text('Ulasan orang tua'));
    await tester.pumpAndSettle();

    final screen = tester.widget<TeacherReviewsScreen>(
      find.byType(TeacherReviewsScreen),
    );
    expect(screen.teacherId, 'teacher-1');
    expect(find.text('dikerjakan pada tahap T15'), findsNothing);
  });
}

class _FakeTeacherDetailRepository extends TeacherDetailRepository {
  _FakeTeacherDetailRepository({
    this.summary = const TeacherRatingSummary(),
    this.reviews = const [],
  });

  final TeacherRatingSummary summary;
  final List<TeacherReview> reviews;

  @override
  Future<TeacherRatingSummary> fetchRatingSummary(String teacherId) async =>
      summary;

  @override
  Future<List<TeacherReview>> fetchReviews(String teacherId) async => reviews;
}

class _FakeAuthRepository extends AuthRepository {
  _FakeAuthRepository(this._profile);

  final UserProfile _profile;

  @override
  bool get isAvailable => true;

  @override
  Future<UserProfile?> currentProfile() async => _profile;
}
