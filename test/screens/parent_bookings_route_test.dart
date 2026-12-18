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
import 'package:luminusa/services/app_config.dart';
import 'package:provider/provider.dart';

const _testConfig = AppConfig(
  supabaseUrl: '',
  supabaseAnonKey: '',
  envFileLoaded: true,
);

void main() {
  testWidgets('menu Pesanan saya membuka daftar untuk parent aktif', (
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

    await tester.tap(find.text('Pesanan saya'));
    await tester.pumpAndSettle();

    final bookingScreen = tester.widget<ParentBookingListScreen>(
      find.byType(ParentBookingListScreen),
    );
    expect(bookingScreen.parentId, 'parent-1');
    expect(find.text('Pesanan saya'), findsOneWidget);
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
}

class _FakeAuthRepository extends AuthRepository {
  _FakeAuthRepository(this._profile);

  final UserProfile _profile;

  @override
  bool get isAvailable => true;

  @override
  Future<UserProfile?> currentProfile() async => _profile;
}
