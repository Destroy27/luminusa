import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:luminusa/models/account_status.dart';
import 'package:luminusa/models/admin_user_summary.dart';
import 'package:luminusa/models/app_failure.dart';
import 'package:luminusa/models/user_role.dart';
import 'package:luminusa/providers/admin_user_provider.dart';
import 'package:luminusa/providers/auth_provider.dart';
import 'package:luminusa/repositories/admin_user_repository.dart';
import 'package:luminusa/repositories/auth_repository.dart';
import 'package:luminusa/routes/app_router.dart';
import 'package:luminusa/screens/admin/admin_capsule_navigation_bar.dart';
import 'package:luminusa/screens/admin/admin_home_screen.dart';
import 'package:luminusa/screens/admin/admin_users_screen.dart';
import 'package:luminusa/screens/home/home_screen.dart';
import 'package:luminusa/services/app_config.dart';
import 'package:luminusa/models/user_profile.dart';
import 'package:luminusa/widgets/state_views.dart';
import 'package:provider/provider.dart';

const _testConfig = AppConfig(
  supabaseUrl: '',
  supabaseAnonKey: '',
  envFileLoaded: true,
);

AdminUserSummary _user(
  String id, {
  UserRole role = UserRole.pengajar,
  AccountStatus status = AccountStatus.active,
}) => AdminUserSummary(
  id: id,
  fullName: 'Pengguna $id',
  email: '$id@example.com',
  role: role,
  accountStatus: status,
  completedBookingsAsTeacher: 3,
  totalBookingsAsTeacher: 4,
  avgRatingAsTeacher: 4.75,
  reviewCountAsTeacher: 8,
);

Future<({AdminUserProvider provider, _FakeRepository repository})> _pumpScreen(
  WidgetTester tester, {
  required List<AdminUserSummary> users,
  UserRole viewerRole = UserRole.admin,
}) async {
  final repository = _FakeRepository(users);
  final userProvider = AdminUserProvider(repository: repository);
  final authProvider = AuthProvider(
    repository: _FakeAuthRepository(
      UserProfile(
        id: 'admin-1',
        email: 'admin@example.com',
        fullName: 'Admin',
        role: viewerRole,
      ),
    ),
    config: _testConfig,
  );
  addTearDown(userProvider.dispose);
  addTearDown(authProvider.dispose);
  await authProvider.restoreSession();

  await tester.pumpWidget(
    MultiProvider(
      providers: [
        ChangeNotifierProvider<AuthProvider>.value(value: authProvider),
        ChangeNotifierProvider<AdminUserProvider>.value(value: userProvider),
      ],
      child: const MaterialApp(home: AdminUsersScreen()),
    ),
  );
  await tester.pumpAndSettle();
  return (provider: userProvider, repository: repository);
}

OutlinedButton _actionButton(WidgetTester tester, String label, int index) {
  return tester.widget<OutlinedButton>(
    find.ancestor(
      of: _actionText(label).at(index),
      matching: find.byType(OutlinedButton),
    ),
  );
}

/// Teks label di dalam tombol aksi saja (bukan chip filter atau status).
Finder _actionText(String label) => find.descendant(
  of: find.byType(OutlinedButton),
  matching: find.text(label),
);

void main() {
  testWidgets('beranda admin dari HomeScreen langsung menampilkan verifikasi dan bisa ke Pengguna', (
    tester,
  ) async {
    final authProvider = AuthProvider(
      repository: _FakeAuthRepository(
        const UserProfile(
          id: 'admin-1',
          email: 'admin@example.com',
          fullName: 'Admin',
          role: UserRole.admin,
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

    expect(find.byType(AdminHomeScreen), findsOneWidget);
    expect(find.text('Verifikasi Pengajar'), findsOneWidget);
    expect(find.text('Segera'), findsNothing);
    await tester.tap(find.text('Pengguna'));
    await tester.pumpAndSettle();

    expect(find.byType(AdminUsersScreen), findsOneWidget);
    expect(find.textContaining('dikerjakan pada tahap T09'), findsNothing);
  });

  testWidgets('daftar menampilkan performa, status, dan aksi', (tester) async {
    await _pumpScreen(
      tester,
      users: [
        _user('pengajar'),
        _user('ortu', role: UserRole.orangTua, status: AccountStatus.suspended),
      ],
    );

    expect(find.text('2 pengguna'), findsOneWidget);
    expect(find.text('Pengguna pengajar'), findsOneWidget);
    expect(find.text('3 dari 4 pesanan selesai'), findsOneWidget);
    expect(find.text('Rating 4,8 dari 8 ulasan'), findsOneWidget);
    expect(find.text('0 pesanan sebagai orang tua'), findsOneWidget);
    expect(_actionText('Suspend'), findsOneWidget);
    expect(_actionText('Blacklist'), findsNWidgets(2));
    expect(_actionText('Aktifkan kembali'), findsOneWidget);
    expect(find.text('0 ulasan ditulis'), findsOneWidget);
  });

  testWidgets('Suspend membuka dialog alasan lalu mengirim ke server', (
    tester,
  ) async {
    final harness = await _pumpScreen(tester, users: [_user('satu')]);

    await tester.tap(_actionText('Suspend'));
    await tester.pumpAndSettle();
    expect(find.textContaining('akan diubah menjadi Suspend'), findsOneWidget);

    await tester.enterText(
      find.byKey(const Key('admin-status-reason')),
      'Sering terlambat',
    );
    await tester.tap(find.widgetWithText(FilledButton, 'Suspend'));
    await tester.pumpAndSettle();

    expect(harness.repository.calls.single.userId, 'satu');
    expect(harness.repository.calls.single.status, AccountStatus.suspended);
    expect(harness.repository.calls.single.reason, 'Sering terlambat');
    expect(find.text('Akun berhasil ditangguhkan (suspend).'), findsOneWidget);
    expect(
      harness.provider.users.single.accountStatus,
      AccountStatus.suspended,
    );
    expect(find.text('Alasan admin: Sering terlambat'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Batal menutup dialog tanpa mengubah status', (tester) async {
    final harness = await _pumpScreen(tester, users: [_user('satu')]);

    await tester.tap(_actionText('Blacklist'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Batal'));
    await tester.pumpAndSettle();

    expect(find.byType(AlertDialog), findsNothing);
    expect(harness.repository.calls, isEmpty);
    expect(harness.provider.users.single.accountStatus, AccountStatus.active);
  });

  testWidgets('gagal dari server ditampilkan dan status tidak berubah', (
    tester,
  ) async {
    final harness = await _pumpScreen(tester, users: [_user('satu')]);
    harness.repository.failure = const AppFailure(
      'Hanya admin yang boleh mengubah status akun.',
      code: 'admin_rejected',
    );

    await tester.tap(_actionText('Suspend'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Suspend'));
    await tester.pumpAndSettle();

    expect(
      find.text('Hanya admin yang boleh mengubah status akun.'),
      findsOneWidget,
    );
    expect(harness.provider.users.single.accountStatus, AccountStatus.active);
    expect(_actionButton(tester, 'Suspend', 0).onPressed, isNotNull);
  });

  testWidgets('akun admin lain tidak punya aksi perubahan status', (
    tester,
  ) async {
    await _pumpScreen(
      tester,
      users: [
        _user('admin-lain', role: UserRole.admin),
        _user('pengajar'),
      ],
    );

    expect(find.text('Akun admin'), findsOneWidget);
    expect(
      find.textContaining('tidak bisa diubah dari aplikasi'),
      findsOneWidget,
    );
    expect(_actionText('Suspend'), findsOneWidget);
    expect(_actionText('Blacklist'), findsOneWidget);
  });

  testWidgets('filter status menyembunyikan pengguna lain', (tester) async {
    await _pumpScreen(
      tester,
      users: [
        _user('aktif'),
        _user('diblokir', status: AccountStatus.blacklisted),
      ],
    );

    await tester.tap(find.widgetWithText(ChoiceChip, 'Blacklist'));
    await tester.pumpAndSettle();

    expect(find.text('1 pengguna'), findsOneWidget);
    expect(find.text('Pengguna diblokir'), findsOneWidget);
    expect(find.text('Pengguna aktif'), findsNothing);
  });

  testWidgets('kegagalan memuat menampilkan pesan dan tombol coba lagi', (
    tester,
  ) async {
    final repository = _FakeRepository(const [])
      ..loadFailure = const AppFailure(
        AdminUserRepository.serverNotReadyMessage,
        code: 'admin_rpc_missing',
      );
    final provider = AdminUserProvider(repository: repository);
    addTearDown(provider.dispose);
    final authProvider = AuthProvider(
      repository: _FakeAuthRepository(
        const UserProfile(
          id: 'admin-1',
          email: 'admin@example.com',
          fullName: 'Admin',
          role: UserRole.admin,
        ),
      ),
      config: _testConfig,
    );
    addTearDown(authProvider.dispose);
    await authProvider.restoreSession();

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider<AuthProvider>.value(value: authProvider),
          ChangeNotifierProvider<AdminUserProvider>.value(value: provider),
        ],
        child: const MaterialApp(home: AdminUsersScreen()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(ErrorStateView), findsOneWidget);
    expect(
      find.text(AdminUserRepository.serverNotReadyMessage),
      findsOneWidget,
    );
  });

  testWidgets('kapsul selalu tiga tab dengan Pengguna terpilih', (
    tester,
  ) async {
    await _pumpScreen(tester, users: [_user('satu')]);

    final capsule = find.byType(AdminCapsuleNavigationBar);
    expect(capsule, findsOneWidget);
    expect(find.byTooltip('Back'), findsNothing);
    for (final label in ['Beranda', 'Pengguna', 'Profil']) {
      expect(
        find.descendant(of: capsule, matching: find.text(label)),
        findsOneWidget,
      );
    }

    final selected = tester
        .widgetList<Semantics>(
          find.descendant(of: capsule, matching: find.byType(Semantics)),
        )
        .where((semantics) => semantics.properties.selected == true);
    expect(selected.map((semantics) => semantics.properties.label), [
      'Daftar Pengguna',
    ]);
  });

  testWidgets(
    'beranda admin memakai kapsul tiga tab dan bisa membuka Pengguna',
    (tester) async {
      final authProvider = AuthProvider(
        repository: _FakeAuthRepository(
          const UserProfile(
            id: 'admin-1',
            email: 'admin@example.com',
            fullName: 'Admin',
            role: UserRole.admin,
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
            home: const AdminHomeScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final capsule = find.byType(AdminCapsuleNavigationBar);
      expect(capsule, findsOneWidget);
      expect(find.byType(NavigationBar), findsNothing);
      for (final label in ['Beranda', 'Pengguna', 'Profil']) {
        expect(
          find.descendant(of: capsule, matching: find.text(label)),
          findsOneWidget,
        );
      }

      await tester.tap(
        find.descendant(of: capsule, matching: find.text('Pengguna')),
      );
      await tester.pumpAndSettle();

      expect(find.byType(AdminUsersScreen), findsOneWidget);
      // Kapsul tetap tiga tab di layar Pengguna.
      for (final label in ['Beranda', 'Pengguna', 'Profil']) {
        expect(
          find.descendant(of: capsule, matching: find.text(label)),
          findsOneWidget,
        );
      }
      // Tanpa koneksi Supabase, daftar pengguna menampilkan pesan gagal,
      // bukan layar kosong atau crash.
      expect(find.byType(ErrorStateView), findsOneWidget);
      expect(find.text('Memuat daftar pengguna...'), findsNothing);
    },
  );

  testWidgets('bukan admin melihat pesan khusus admin', (tester) async {
    await _pumpScreen(
      tester,
      users: [_user('satu')],
      viewerRole: UserRole.orangTua,
    );

    expect(find.text('Khusus admin'), findsOneWidget);
    expect(find.text('Pengguna satu'), findsNothing);
  });

  testWidgets('tampilan tetap rapi di HP 360 lebar dengan huruf 1,3 kali', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 740);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 1.3;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

    await _pumpScreen(tester, users: [_user('satu')]);

    expect(_actionText('Suspend'), findsOneWidget);
    expect(_actionText('Blacklist'), findsOneWidget);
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

class _FakeRepository extends AdminUserRepository {
  _FakeRepository(this.users);

  final List<AdminUserSummary> users;
  final calls = <({String userId, AccountStatus status, String reason})>[];
  AppFailure? loadFailure;
  AppFailure? failure;

  @override
  Future<List<AdminUserSummary>> fetchUsers() async {
    final problem = loadFailure;
    if (problem != null) throw problem;
    return users;
  }

  @override
  Future<void> setAccountStatus({
    required String userId,
    required AccountStatus status,
    String reason = '',
  }) async {
    final problem = failure;
    if (problem != null) throw problem;
    calls.add((userId: userId, status: status, reason: reason));
  }
}
