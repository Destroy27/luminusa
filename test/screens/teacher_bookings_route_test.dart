import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:luminusa/models/user_profile.dart';
import 'package:luminusa/models/user_role.dart';
import 'package:luminusa/providers/auth_provider.dart';
import 'package:luminusa/repositories/auth_repository.dart';
import 'package:luminusa/routes/app_router.dart';
import 'package:luminusa/routes/app_routes.dart';
import 'package:luminusa/screens/booking/teacher_booking_list_screen.dart';
import 'package:luminusa/screens/home/home_screen.dart';
import 'package:luminusa/screens/profile/profile_screen.dart';
import 'package:luminusa/services/app_config.dart';
import 'package:provider/provider.dart';

const _testConfig = AppConfig(
  supabaseUrl: '',
  supabaseAnonKey: '',
  envFileLoaded: true,
);

void main() {
  testWidgets('menu Pesanan masuk membuka pesanan untuk pengajar aktif', (
    tester,
  ) async {
    final provider = AuthProvider(
      repository: _FakeAuthRepository(
        const UserProfile(
          id: 'teacher-1',
          email: 'teacher@example.com',
          fullName: 'Pengajar Contoh',
          role: UserRole.pengajar,
        ),
      ),
      config: _testConfig,
    );
    addTearDown(provider.dispose);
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

    expect(find.text('Menu utama'), findsOneWidget);
    expect(find.text('Pesanan masuk'), findsOneWidget);
    expect(find.text('Kelola latihan'), findsOneWidget);

    await tester.tap(find.text('Pesanan masuk'));
    await tester.pumpAndSettle();

    final screen = tester.widget<TeacherBookingListScreen>(
      find.byType(TeacherBookingListScreen),
    );
    expect(screen.teacherId, 'teacher-1');
    expect(find.text('Pesanan masuk'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('menu Profil mempertahankan navigasi pengajar', (tester) async {
    await tester.binding.setSurfaceSize(const Size(360, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    final provider = AuthProvider(
      repository: _FakeAuthRepository(
        const UserProfile(
          id: 'teacher-1',
          email: 'teacher@example.com',
          fullName: 'Pengajar Contoh',
          role: UserRole.pengajar,
        ),
      ),
      config: _testConfig,
    );
    addTearDown(provider.dispose);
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

    await tester.ensureVisible(find.text('Profil saya'));
    await tester.tap(find.text('Profil saya'));
    await tester.pumpAndSettle();

    expect(find.byType(ProfileScreen), findsOneWidget);
    expect(find.byType(RoleNavigationBar), findsOneWidget);
    expect(find.text('Beranda'), findsOneWidget);
    expect(find.text('Profil'), findsOneWidget);

    await tester.tap(find.text('Beranda'));
    await tester.pumpAndSettle();
    expect(find.text('Menu utama'), findsOneWidget);
  });

  testWidgets('route pesanan pengajar menolak ID yang kosong', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        onGenerateRoute: AppRouter.onGenerateRoute,
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () {
              Navigator.of(context).pushNamed(AppRoutes.teacherBookings);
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
        'Data akun pengajar tidak tersedia. Kembali ke beranda, lalu coba lagi.',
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
