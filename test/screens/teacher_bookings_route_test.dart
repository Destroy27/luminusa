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

    await tester.tap(find.text('Pesanan masuk'));
    await tester.pumpAndSettle();

    final screen = tester.widget<TeacherBookingListScreen>(
      find.byType(TeacherBookingListScreen),
    );
    expect(screen.teacherId, 'teacher-1');
    expect(find.text('Pesanan masuk'), findsOneWidget);
    expect(tester.takeException(), isNull);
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
