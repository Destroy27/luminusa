import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:luminusa/models/user_profile.dart';
import 'package:luminusa/models/user_role.dart';
import 'package:luminusa/models/practice_assignment.dart';
import 'package:luminusa/models/question.dart';
import 'package:luminusa/providers/auth_provider.dart';
import 'package:luminusa/repositories/practice_assignment_repository.dart';
import 'package:luminusa/repositories/auth_repository.dart';
import 'package:luminusa/repositories/question_repository.dart';
import 'package:luminusa/routes/app_routes.dart';
import 'package:luminusa/screens/home/home_screen.dart';
import 'package:luminusa/screens/practice/teacher_practice_screen.dart';
import 'package:luminusa/services/app_config.dart';
import 'package:luminusa/theme/app_theme.dart';
import 'package:provider/provider.dart';

void main() {
  testWidgets('menu pengajar membuka kelola latihan untuk akun aktif', (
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
      config: const AppConfig(
        supabaseUrl: '',
        supabaseAnonKey: '',
        envFileLoaded: true,
      ),
    );
    addTearDown(authProvider.dispose);
    await authProvider.restoreSession();

    String? openedRoute;
    Object? openedArguments;
    await tester.pumpWidget(
      ChangeNotifierProvider<AuthProvider>.value(
        value: authProvider,
        child: MaterialApp(
          home: const HomeScreen(),
          onGenerateRoute: (settings) {
            openedRoute = settings.name;
            openedArguments = settings.arguments;
            return MaterialPageRoute<void>(
              builder: (_) => const Scaffold(
                body: Center(child: Text('Menu latihan terbuka')),
              ),
            );
          },
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Kelola latihan'));
    await tester.tap(find.text('Kelola latihan'));
    await tester.pumpAndSettle();

    expect(openedRoute, AppRoutes.teacherPractice);
    expect(openedArguments, 'teacher-1');
    expect(find.text('Menu latihan terbuka'), findsOneWidget);
  });

  testWidgets(
    'menampilkan hasil latihan dan mengunci soal yang sudah dikirim',
    (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: TeacherPracticeScreen(
            teacherId: 'teacher-1',
            questionRepository: _MemoryQuestionRepository([
              _question('question-1'),
            ]),
            assignmentRepository: _MemoryAssignmentRepository(),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.text('Soal saya'), findsOneWidget);
      expect(find.text('Tambah'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Latihan pecahan'),
        300,
        scrollable: find.byType(Scrollable).first,
      );

      expect(find.text('Latihan pecahan'), findsOneWidget);
      expect(find.text('Orang Tua · Matematika · Kelas 4'), findsOneWidget);
      expect(
        find.text('Skor terbaru: 1 dari 2 (1 kali dikerjakan)'),
        findsOneWidget,
      );
      await tester.drag(find.byType(Scrollable).first, const Offset(0, 900));
      await tester.pumpAndSettle();
      expect(find.textContaining('Sudah ditugaskan'), findsOneWidget);
      expect(
        tester.widget<Checkbox>(find.byType(Checkbox).first).onChanged,
        isNotNull,
      );
      for (final icon in [Icons.edit_outlined, Icons.delete_outline]) {
        expect(
          tester
              .widget<IconButton>(
                find.ancestor(
                  of: find.byIcon(icon),
                  matching: find.byType(IconButton),
                ),
              )
              .onPressed,
          isNull,
        );
      }
      expect(tester.takeException(), isNull);
    },
  );
}

class _FakeAuthRepository extends AuthRepository {
  _FakeAuthRepository(this._profile);

  final UserProfile _profile;

  @override
  bool get isAvailable => true;

  @override
  Future<UserProfile?> currentProfile() async => _profile;
}

Question _question(String id) => Question(
  id: id,
  subject: 'Matematika',
  gradeLevel: 4,
  prompt: 'Berapakah 2 + 2?',
  options: const ['3', '4', '5', '6'],
  correctOptionIndex: 1,
);

class _MemoryQuestionRepository extends QuestionRepository {
  _MemoryQuestionRepository(this.questions);

  final List<Question> questions;

  @override
  Future<List<Question>> fetchForTeacher(String teacherId) async => questions;
}

class _MemoryAssignmentRepository extends PracticeAssignmentRepository {
  @override
  Future<List<PracticeRecipient>> fetchTeacherRecipients() async => [
    PracticeRecipient(
      bookingId: 'booking-1',
      parentId: 'parent-1',
      parentName: 'Orang Tua',
      subject: 'Matematika',
      scheduledAt: DateTime(2026),
    ),
  ];

  @override
  Future<Set<String>> fetchAssignedQuestionIds() async => {'question-1'};

  @override
  Future<List<PracticeAssignmentSummary>> fetchTeacherAssignments() async => [
    PracticeAssignmentSummary(
      id: 'assignment-1',
      title: 'Latihan pecahan',
      subject: 'Matematika',
      gradeLevel: 4,
      counterpartName: 'Orang Tua',
      createdAt: DateTime(2026),
      attemptCount: 1,
      latestScore: 1,
      latestTotal: 2,
      bestScore: 1,
    ),
  ];
}
