import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:luminusa/models/booking.dart';
import 'package:luminusa/models/report.dart';
import 'package:luminusa/models/user_profile.dart';
import 'package:luminusa/models/user_role.dart';
import 'package:luminusa/providers/auth_provider.dart';
import 'package:luminusa/repositories/auth_repository.dart';
import 'package:luminusa/repositories/booking_repository.dart';
import 'package:luminusa/repositories/report_draft_repository.dart';
import 'package:luminusa/repositories/report_repository.dart';
import 'package:luminusa/routes/app_router.dart';
import 'package:luminusa/routes/app_routes.dart';
import 'package:luminusa/screens/home/home_screen.dart';
import 'package:luminusa/screens/report/report_form_screen.dart';
import 'package:luminusa/services/app_config.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _testConfig = AppConfig(
  supabaseUrl: '',
  supabaseAnonKey: '',
  envFileLoaded: true,
);

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets(
    'form laporan menampilkan data sesi selesai dan mengirim laporan',
    (tester) async {
      final reportRepository = _MemoryReportRepository();
      await tester.binding.setSurfaceSize(const Size(390, 844));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(
        MaterialApp(
          home: ReportFormScreen(
            teacherId: 'teacher-1',
            bookingRepository: _MemoryBookingRepository([
              _booking('completed-1', BookingStatus.selesai),
              _booking('waiting-1', BookingStatus.menunggu),
            ]),
            reportRepository: reportRepository,
            draftRepository: ReportDraftRepository(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Matematika'), findsWidgets);
      expect(find.text('Kirim laporan'), findsOneWidget);

      await tester.enterText(find.byType(TextFormField).first, 'Pecahan');
      await tester.tap(find.text('Kirim laporan'));
      await tester.pumpAndSettle();

      expect(reportRepository.createdReport?.material, 'Pecahan');
      expect(reportRepository.createdReport?.bookingId, 'completed-1');
      expect(
        find.text('Laporan untuk sesi ini sudah dikirim.'),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'menampilkan status kosong jika pengajar belum punya sesi selesai',
    (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: ReportFormScreen(
            teacherId: 'teacher-1',
            bookingRepository: _MemoryBookingRepository([
              _booking('waiting-1', BookingStatus.menunggu),
            ]),
            reportRepository: _MemoryReportRepository(),
            draftRepository: ReportDraftRepository(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.text('Belum ada sesi selesai yang dapat dibuatkan laporan.'),
        findsOneWidget,
      );
      expect(find.text('Kirim laporan'), findsNothing);
    },
  );

  testWidgets('route menolak teacher ID kosong dan menerima ID valid', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        onGenerateRoute: AppRouter.onGenerateRoute,
        home: Builder(
          builder: (context) => Column(
            children: [
              TextButton(
                onPressed: () =>
                    Navigator.of(context)
                        .pushNamed(AppRoutes.teacherReportForm),
                child: const Text('Buka tanpa ID'),
              ),
              TextButton(
                onPressed: () => Navigator.of(context).pushNamed(
                  AppRoutes.teacherReportForm,
                  arguments: 'teacher-1',
                ),
                child: const Text('Buka laporan'),
              ),
            ],
          ),
        ),
      ),
    );

    await tester.tap(find.text('Buka tanpa ID'));
    await tester.pumpAndSettle();
    expect(
      find.text(
        'Data akun pengajar tidak tersedia. Kembali ke beranda, lalu coba lagi.',
      ),
      findsOneWidget,
    );

    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.tap(find.text('Buka laporan'));
    await tester.pumpAndSettle();
    expect(find.byType(ReportFormScreen), findsOneWidget);
    expect(find.text('Isi laporan sesi'), findsOneWidget);
  });

  testWidgets('menu guru membuka form T22 dengan ID guru aktif', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(360, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final provider = AuthProvider(
      repository: _FakeAuthRepository(
        const UserProfile(
          id: 'teacher-1',
          email: 'teacher@example.com',
          fullName: 'Guru Test',
          role: UserRole.pengajar,
        ),
      ),
      config: _testConfig,
    );
    await provider.restoreSession();

    await tester.pumpWidget(
      ChangeNotifierProvider<AuthProvider>.value(
        value: provider,
        child: MaterialApp(
          onGenerateRoute: AppRouter.onGenerateRoute,
          home: const HomeScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Isi laporan sesi'));
    await tester.tap(find.text('Isi laporan sesi'));
    await tester.pumpAndSettle();

    final screen = tester.widget<ReportFormScreen>(
      find.byType(ReportFormScreen),
    );
    expect(screen.teacherId, 'teacher-1');
    provider.dispose();
  });
}

Booking _booking(String id, BookingStatus status) {
  return Booking(
    id: id,
    parentId: 'parent-1',
    teacherId: 'teacher-1',
    subject: 'Matematika',
    scheduledAt: DateTime(2026, 12, 18, 10),
    endAt: DateTime(2026, 12, 18, 11),
    status: status,
  );
}

class _MemoryBookingRepository extends BookingRepository {
  _MemoryBookingRepository(this.bookings);

  final List<Booking> bookings;

  @override
  Future<List<Booking>> fetchForTeacher(String teacherId) async => bookings;
}

class _MemoryReportRepository extends ReportRepository {
  Report? createdReport;

  @override
  Future<Report?> fetchByBookingId(String bookingId) async => createdReport;

  @override
  Future<Report> createReport(Report report) async {
    createdReport = report;
    return report;
  }
}

class _FakeAuthRepository extends AuthRepository {
  _FakeAuthRepository(this._profile);

  final UserProfile _profile;

  @override
  bool get isAvailable => true;

  @override
  Future<UserProfile?> currentProfile() async => _profile;
}
