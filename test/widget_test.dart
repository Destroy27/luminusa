import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:luminusa/models/user_role.dart';
import 'package:luminusa/providers/auth_provider.dart';
import 'package:luminusa/repositories/auth_repository.dart';
import 'package:luminusa/screens/auth/login_screen.dart';
import 'package:luminusa/screens/auth/register_screen.dart';
import 'package:luminusa/screens/home/home_screen.dart';
import 'package:luminusa/services/app_config.dart';
import 'package:luminusa/theme/app_theme.dart';
import 'package:provider/provider.dart';

/// Konfigurasi kosong dipakai agar pengujian tidak menyentuh jaringan.
const _testConfig = AppConfig(
  supabaseUrl: '',
  supabaseAnonKey: '',
  envFileLoaded: true,
);

Widget _wrap(Widget child) {
  return ChangeNotifierProvider<AuthProvider>(
    create: (_) =>
        AuthProvider(repository: AuthRepository(), config: _testConfig),
    child: MaterialApp(theme: AppTheme.light, home: child),
  );
}

/// Ukuran layar seperti ponsel biasa agar isi form tidak terpotong.
Future<void> _pumpPhone(WidgetTester tester, Widget child) async {
  await tester.binding.setSurfaceSize(const Size(420, 900));
  addTearDown(() => tester.binding.setSurfaceSize(null));
  await tester.pumpWidget(_wrap(child));
  await tester.pumpAndSettle();
}

void main() {
  group('Navigasi bawah T04', () {
    testWidgets('Navigasi mengirim indeks destinasi yang diketuk', (
      tester,
    ) async {
      var selectedIndex = -1;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            bottomNavigationBar: RoleNavigationBar(
              role: UserRole.orangTua,
              selectedIndex: 0,
              onDestinationSelected: (index) => selectedIndex = index,
            ),
          ),
        ),
      );

      await tester.tap(find.text('Profil'));
      await tester.pump();

      expect(selectedIndex, 1);
    });

    testWidgets('Orang tua mendapatkan menu Beranda dan Profil', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            bottomNavigationBar: RoleNavigationBar(
              role: UserRole.orangTua,
              selectedIndex: 0,
              onDestinationSelected: (_) {},
            ),
          ),
        ),
      );

      expect(find.text('Beranda'), findsOneWidget);
      expect(find.text('Profil'), findsOneWidget);
      expect(find.text('Verifikasi'), findsNothing);
    });

    testWidgets('Admin mendapatkan menu Beranda dan Verifikasi', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            bottomNavigationBar: RoleNavigationBar(
              role: UserRole.admin,
              selectedIndex: 0,
              onDestinationSelected: (_) {},
            ),
          ),
        ),
      );

      expect(find.text('Beranda'), findsOneWidget);
      expect(find.text('Verifikasi'), findsOneWidget);
      expect(find.text('Profil'), findsNothing);
    });
  });

  testWidgets('Login menampilkan pesan validasi saat form kosong', (
    tester,
  ) async {
    await _pumpPhone(tester, const LoginScreen());

    expect(find.text('Masuk'), findsWidgets);

    await tester.tap(find.widgetWithText(FilledButton, 'Masuk'));
    await tester.pumpAndSettle();

    expect(find.text('Email wajib diisi.'), findsOneWidget);
    expect(find.text('Kata sandi wajib diisi.'), findsOneWidget);
  });

  testWidgets('Register menyediakan pilihan peran Orang Tua dan Pengajar', (
    tester,
  ) async {
    await _pumpPhone(tester, const RegisterScreen());

    expect(find.byType(RegisterScreen), findsOneWidget);
    expect(find.text(UserRole.orangTua.label), findsWidgets);
    expect(find.text(UserRole.pengajar.label), findsWidgets);
  });

  group('AuthProvider saat Supabase belum diisi', () {
    AuthProvider buildProvider() =>
        AuthProvider(repository: AuthRepository(), config: _testConfig);

    test('signUp memberi pesan petunjuk .env, bukan crash', () async {
      final provider = buildProvider();

      final success = await provider.signUp(
        fullName: 'Pasek Ary',
        email: 'pasek@email.com',
        password: 'rahasia123',
        role: UserRole.orangTua,
      );

      expect(success, isFalse);
      expect(provider.isSignedIn, isFalse);
      expect(provider.errorMessage, contains('Kunci Supabase belum diisi'));
      expect(provider.isBusy, isFalse);
    });

    test('signIn memberi pesan petunjuk .env, bukan crash', () async {
      final provider = buildProvider();

      final success = await provider.signIn(
        email: 'pasek@email.com',
        password: 'rahasia123',
      );

      expect(success, isFalse);
      expect(provider.isSignedIn, isFalse);
      expect(provider.errorMessage, contains('.env'));
    });
  });
}
