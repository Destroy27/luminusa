import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:geolocator/geolocator.dart';
import 'package:luminusa/models/user_profile.dart';
import 'package:luminusa/models/user_role.dart';
import 'package:luminusa/providers/auth_provider.dart';
import 'package:luminusa/repositories/auth_repository.dart';
import 'package:luminusa/screens/profile/teacher_profile_form_screen.dart';
import 'package:luminusa/services/app_config.dart';
import 'package:luminusa/services/location_service.dart';
import 'package:provider/provider.dart';

void main() {
  testWidgets('GPS coordinates fill the teacher location after confirmation', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(800, 1600));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final provider = AuthProvider(
      repository: _FakeAuthRepository(),
      config: const AppConfig(
        supabaseUrl: 'https://example.test',
        supabaseAnonKey: 'public-test-key',
        envFileLoaded: true,
      ),
    );
    addTearDown(provider.dispose);
    await provider.signIn(email: 'teacher@example.test', password: 'password');

    await tester.pumpWidget(
      ChangeNotifierProvider<AuthProvider>.value(
        value: provider,
        child: MaterialApp(
          home: TeacherProfileFormScreen(
            locationService: _FakeLocationService(),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Gunakan lokasi GPS'));
    await tester.tap(find.text('Gunakan lokasi GPS'));
    await tester.pumpAndSettle();

    expect(find.text('Gunakan lokasi saat ini?'), findsOneWidget);
    expect(find.text('Gunakan lokasi GPS'), findsOneWidget);
    await tester.tap(find.text('Gunakan lokasi').last);
    await tester.pumpAndSettle();

    final locationField = tester.widget<TextFormField>(
      find.byType(TextFormField).last,
    );
    expect(locationField.controller?.text, 'GPS -8.11200, 115.08900');
  });
}

class _FakeAuthRepository extends AuthRepository {
  @override
  bool get isAvailable => true;

  @override
  Future<UserProfile> signIn({
    required String email,
    required String password,
  }) async => const UserProfile(
    id: 'teacher-1',
    email: 'teacher@example.test',
    fullName: 'Pengajar Uji',
    role: UserRole.pengajar,
  );
}

class _FakeLocationService extends LocationService {
  @override
  Future<Position> getCurrentPosition() async => Position(
    latitude: -8.112,
    longitude: 115.089,
    timestamp: DateTime(2026, 12, 19),
    accuracy: 3,
    altitude: 0,
    altitudeAccuracy: 1,
    heading: 0,
    headingAccuracy: 1,
    speed: 0,
    speedAccuracy: 1,
    isMocked: true,
  );
}
