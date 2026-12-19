import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:luminusa/models/user_profile.dart';
import 'package:luminusa/models/user_role.dart';
import 'package:luminusa/providers/auth_provider.dart';
import 'package:luminusa/repositories/auth_repository.dart';
import 'package:luminusa/repositories/profile_repository.dart';
import 'package:luminusa/routes/app_router.dart';
import 'package:luminusa/screens/admin/admin_capsule_navigation_bar.dart';
import 'package:luminusa/screens/admin/admin_home_screen.dart';
import 'package:luminusa/screens/admin/admin_verification_screen.dart';
import 'package:luminusa/screens/profile/profile_screen.dart';
import 'package:luminusa/services/app_config.dart';
import 'package:provider/provider.dart';

const _testConfig = AppConfig(
  supabaseUrl: '',
  supabaseAnonKey: '',
  envFileLoaded: true,
);

UserProfile _teacher(String id, {String? ktmUrl}) => UserProfile(
  id: id,
  email: '$id@example.com',
  fullName: 'Pengajar $id',
  role: UserRole.pengajar,
  ktmUrl: ktmUrl,
  subjects: const ['Matematika'],
  hourlyRate: 75000,
  locationName: 'Denpasar',
);

Future<_Harness> _pumpScreen(
  WidgetTester tester, {
  required List<UserProfile> pending,
}) async {
  final provider = _createProvider(pending);
  addTearDown(provider.dispose);
  await provider.restoreSession();

  await tester.pumpWidget(
    ChangeNotifierProvider<AuthProvider>.value(
      value: provider,
      child: const MaterialApp(home: AdminVerificationScreen()),
    ),
  );
  await tester.pumpAndSettle();
  return _Harness(provider, pending);
}

AuthProvider _createProvider(List<UserProfile> pending) {
  return AuthProvider(
    repository: _FakeAuthRepository(
      const UserProfile(
        id: 'admin-1',
        email: 'admin@example.com',
        fullName: 'Admin',
        role: UserRole.admin,
      ),
    ),
    config: _testConfig,
    profileRepository: _FakeProfileRepository(pending),
  );
}

class _Harness {
  _Harness(this.provider, this.pending);

  final AuthProvider provider;
  final List<UserProfile> pending;

  _FakeProfileRepository get repository =>
      provider.profileRepository as _FakeProfileRepository;
}

FilledButton _approveButton(WidgetTester tester, int card) {
  return tester.widget<FilledButton>(
    find.ancestor(
      of: find.text('Setujui').at(card),
      matching: find.byType(FilledButton),
    ),
  );
}

OutlinedButton _rejectButton(WidgetTester tester, int card) {
  return tester.widget<OutlinedButton>(
    find.ancestor(
      of: find.text('Tolak').at(card),
      matching: find.byType(OutlinedButton),
    ),
  );
}

void main() {
  testWidgets('Setujui nonaktif bila foto KTM belum ada', (tester) async {
    await _pumpScreen(
      tester,
      pending: [
        _teacher('dengan-ktm', ktmUrl: 'https://example.com/ktm.jpg'),
        _teacher('tanpa-ktm'),
      ],
    );

    expect(find.text('2 pengajar menunggu keputusan'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text(
        'Pengajar ini belum mengunggah foto KTM. Minta pengajar mengunggahnya dulu sebelum disetujui.',
      ),
      200,
    );
    expect(
      find.text(
        'Pengajar ini belum mengunggah foto KTM. Minta pengajar mengunggahnya dulu sebelum disetujui.',
      ),
      findsOneWidget,
    );
    expect(_approveButton(tester, 0).onPressed, isNotNull);
    expect(_approveButton(tester, 1).onPressed, isNull);
    expect(_rejectButton(tester, 1).onPressed, isNotNull);
    expect(tester.takeException(), isNull);
  });

  testWidgets('hanya kartu yang diproses menampilkan spinner', (tester) async {
    final harness = await _pumpScreen(
      tester,
      pending: [_teacher('satu'), _teacher('dua')],
    );
    final gate = Completer<void>();
    harness.repository.gate = gate;

    await tester.tap(find.text('Tolak').first);
    await tester.pump();

    expect(find.text('Memproses...'), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(_rejectButton(tester, 1).onPressed, isNull);
    // Kartu pertama sedang memproses, jadi hanya ada satu tombol "Setujui".
    expect(_approveButton(tester, 0).onPressed, isNull);

    gate.complete();
    await tester.pumpAndSettle();

    expect(harness.repository.calls.single.userId, 'satu');
    expect(harness.repository.calls.single.verified, isFalse);
    expect(find.text('Memproses...'), findsNothing);
    expect(_rejectButton(tester, 1).onPressed, isNotNull);
  });

  testWidgets('tombol Lihat membuka penampil foto KTM', (tester) async {
    await _pumpScreen(
      tester,
      pending: [_teacher('dengan-ktm', ktmUrl: 'https://example.com/ktm.jpg')],
    );

    await tester.tap(find.text('Lihat'));
    await tester.pumpAndSettle();

    expect(find.byType(InteractiveViewer), findsOneWidget);
    expect(find.byType(Dialog), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.tap(find.byTooltip('Tutup'));
    await tester.pumpAndSettle();
    expect(find.byType(Dialog), findsNothing);
  });

  testWidgets('kapsul admin memiliki tiga tab dengan Beranda terpilih', (
    tester,
  ) async {
    await _pumpScreen(tester, pending: [_teacher('satu')]);

    expect(find.byType(AdminCapsuleNavigationBar), findsOneWidget);
    expect(find.byType(NavigationBar), findsNothing);
    for (final label in ['Beranda', 'Pengguna', 'Profil']) {
      expect(find.text(label), findsOneWidget);
    }

    final selected = tester
        .widgetList<Semantics>(
          find.descendant(
            of: find.byType(AdminCapsuleNavigationBar),
            matching: find.byType(Semantics),
          ),
        )
        .where((semantics) => semantics.properties.selected == true);
    expect(selected.map((semantics) => semantics.properties.label), [
      'Beranda Verifikasi',
    ]);
  });

  testWidgets('beranda admin langsung menampilkan verifikasi dan filter segmen', (
    tester,
  ) async {
    final provider = _createProvider([
      _teacher('dengan-ktm', ktmUrl: 'https://example.com/ktm.jpg'),
      _teacher('tanpa-ktm'),
    ]);
    addTearDown(provider.dispose);
    await provider.restoreSession();

    await tester.pumpWidget(
      ChangeNotifierProvider<AuthProvider>.value(
        value: provider,
        child: MaterialApp(
          onGenerateRoute: AppRouter.onGenerateRoute,
          home: const AdminHomeScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Verifikasi Pengajar'), findsOneWidget);
    expect(find.text('Menu admin'), findsNothing);
    expect(find.text('Pengajar dengan-ktm'), findsOneWidget);

    await tester.tap(find.text('Siap (1)'));
    await tester.pumpAndSettle();
    expect(find.text('Pengajar dengan-ktm'), findsOneWidget);
    expect(find.text('Pengajar tanpa-ktm'), findsNothing);

    await tester.tap(find.text('Belum KTM (1)'));
    await tester.pumpAndSettle();
    expect(find.text('Pengajar dengan-ktm'), findsNothing);
    expect(find.text('Pengajar tanpa-ktm'), findsOneWidget);
  });

  testWidgets('tab Beranda menutup layar dan tab Profil membuka profil', (
    tester,
  ) async {
    final provider = _createProvider([_teacher('satu')]);
    addTearDown(provider.dispose);
    await provider.restoreSession();

    await tester.pumpWidget(
      ChangeNotifierProvider<AuthProvider>.value(
        value: provider,
        child: MaterialApp(
          onGenerateRoute: AppRouter.onGenerateRoute,
          home: Builder(
            builder: (context) => Scaffold(
              body: TextButton(
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const AdminVerificationScreen(),
                  ),
                ),
                child: const Text('Buka'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Buka'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Beranda'));
    await tester.pumpAndSettle();
    expect(find.byType(AdminVerificationScreen), findsNothing);

    await tester.tap(find.text('Buka'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Profil'));
    await tester.pumpAndSettle();
    expect(find.byType(ProfileScreen), findsOneWidget);
  });

  testWidgets('tab profil admin memakai kapsul bawah tanpa tombol kembali', (
    tester,
  ) async {
    final provider = _createProvider([_teacher('satu')]);
    addTearDown(provider.dispose);
    await provider.restoreSession();

    await tester.pumpWidget(
      ChangeNotifierProvider<AuthProvider>.value(
        value: provider,
        child: MaterialApp(
          onGenerateRoute: AppRouter.onGenerateRoute,
          home: Builder(
            builder: (context) => Scaffold(
              body: TextButton(
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const AdminVerificationScreen(),
                  ),
                ),
                child: const Text('Buka'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Buka'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Profil'));
    await tester.pumpAndSettle();

    expect(find.byType(ProfileScreen), findsOneWidget);
    expect(find.byType(AdminCapsuleNavigationBar), findsOneWidget);
    expect(find.byTooltip('Back'), findsNothing);
    expect(find.text('Beranda'), findsOneWidget);
    expect(find.text('Pengguna'), findsOneWidget);
    expect(find.text('Profil'), findsOneWidget);
  });

  testWidgets('tampilan tetap rapi di HP 360 lebar dengan huruf 1,3 kali', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 740);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 1.3;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

    await _pumpScreen(tester, pending: [_teacher('satu')]);

    expect(find.text('Setujui'), findsOneWidget);
    expect(tester.takeException(), isNull);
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

class _FakeProfileRepository extends ProfileRepository {
  _FakeProfileRepository(this.pending);

  final List<UserProfile> pending;
  final calls = <({String userId, bool verified})>[];

  /// Bila terisi, penolakan/persetujuan menunggu hingga completer selesai.
  Completer<void>? gate;

  @override
  Future<List<UserProfile>> fetchPendingTeachers() async => pending;

  @override
  Future<void> setTeacherVerification({
    required String userId,
    required bool verified,
  }) async {
    calls.add((userId: userId, verified: verified));
    await gate?.future;
  }
}
