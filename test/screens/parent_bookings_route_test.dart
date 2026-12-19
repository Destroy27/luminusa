import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:luminusa/models/user_profile.dart';
import 'package:luminusa/models/user_role.dart';
import 'package:luminusa/providers/auth_provider.dart';
import 'package:luminusa/repositories/auth_repository.dart';
import 'package:luminusa/routes/app_router.dart';
import 'package:luminusa/routes/app_routes.dart';
import 'package:luminusa/screens/booking/parent_booking_list_screen.dart';
import 'package:luminusa/screens/home/home_screen.dart';
import 'package:luminusa/screens/profile/profile_screen.dart';
import 'package:luminusa/screens/practice/practice_screen.dart';
import 'package:luminusa/screens/report/parent_report_list_screen.dart';
import 'package:luminusa/screens/search/teacher_search_screen.dart';
import 'package:luminusa/services/app_config.dart';
import 'package:provider/provider.dart';

const _testConfig = AppConfig(
  supabaseUrl: '',
  supabaseAnonKey: '',
  envFileLoaded: true,
);

void main() {
  testWidgets('capsule nav membuka tab dan tetap ada antarhalaman', (
    tester,
  ) async {
    final provider = AuthProvider(
      repository: _FakeAuthRepository(
        const UserProfile(
          id: 'parent-1',
          email: 'parent@example.com',
          fullName: 'Orang Tua',
          role: UserRole.orangTua,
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

    for (final label in ['Cari', 'Riwayat', 'Laporan', 'Latihan', 'Profil']) {
      expect(find.text(label), findsOneWidget);
    }
    expect(find.bySemanticsLabel('Luminusa'), findsOneWidget);
    expect(find.text('Halo, Orang'), findsOneWidget);

    await tester.tap(find.text('Riwayat'));
    await tester.pumpAndSettle();

    final bookingScreen = tester.widget<ParentBookingListScreen>(
      find.byType(ParentBookingListScreen),
    );
    expect(bookingScreen.parentId, 'parent-1');
    expect(find.text('Riwayat'), findsWidgets);
    expect(find.text('Latihan'), findsOneWidget);
    expect(find.bySemanticsLabel('Luminusa'), findsOneWidget);
    expect(find.text('Halo, Orang'), findsNothing);
    expect(
      tester
          .widget<ParentCapsuleNavigationBar>(
            find.byType(ParentCapsuleNavigationBar),
          )
          .selectedIndex,
      1,
    );

    await tester.tap(find.text('Cari'));
    await tester.pumpAndSettle();
    expect(find.byType(TeacherSearchScreen), findsOneWidget);
    expect(
      tester
          .widget<ParentCapsuleNavigationBar>(
            find.byType(ParentCapsuleNavigationBar),
          )
          .selectedIndex,
      0,
    );

    await tester.tap(find.text('Laporan'));
    await tester.pumpAndSettle();

    final reportScreen = tester.widget<ParentReportListScreen>(
      find.byType(ParentReportListScreen),
    );
    expect(reportScreen.parentId, 'parent-1');
    expect(find.text('Riwayat'), findsOneWidget);
    expect(find.bySemanticsLabel('Luminusa'), findsOneWidget);
    expect(find.text('Halo, Orang'), findsNothing);

    await tester.tap(find.text('Latihan'));
    await tester.pumpAndSettle();
    expect(find.byType(PracticeScreen), findsOneWidget);
    expect(find.text('Latihan'), findsWidgets);
    expect(find.bySemanticsLabel('Luminusa'), findsOneWidget);
    expect(find.text('Halo, Orang'), findsNothing);

    await tester.tap(find.text('Profil'));
    await tester.pumpAndSettle();
    expect(find.byType(ProfileScreen), findsOneWidget);
    expect(find.byType(AppBar), findsOneWidget);
    expect(find.byIcon(Icons.logout), findsOneWidget);
    expect(find.text('Latihan'), findsOneWidget);
    expect(find.bySemanticsLabel('Luminusa'), findsOneWidget);
    expect(find.text('Halo, Orang'), findsNothing);
    provider.dispose();
  });

  testWidgets('route daftar pesanan menolak parent ID yang tidak tersedia', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        onGenerateRoute: AppRouter.onGenerateRoute,
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () {
              Navigator.of(context).pushNamed(AppRoutes.parentBookings);
            },
            child: const Text('Buka pesanan'),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Buka pesanan'));
    await tester.pumpAndSettle();

    expect(
      find.text(
        'Data akun tidak tersedia. Kembali ke beranda, lalu coba lagi.',
      ),
      findsOneWidget,
    );
  });

  testWidgets('route laporan menolak parent ID yang tidak tersedia', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        onGenerateRoute: AppRouter.onGenerateRoute,
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () {
              Navigator.of(context).pushNamed(AppRoutes.parentReports);
            },
            child: const Text('Buka laporan'),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Buka laporan'));
    await tester.pumpAndSettle();

    expect(
      find.text(
        'Data akun orang tua tidak tersedia. Kembali ke beranda, lalu coba lagi.',
      ),
      findsOneWidget,
    );
  });
}

class _FakeAuthRepository extends AuthRepository {
  _FakeAuthRepository(this._profile);

  final UserProfile _profile;

  @override
  bool get isAvailable => true;

  @override
  Future<UserProfile?> currentProfile() async => _profile;
}
