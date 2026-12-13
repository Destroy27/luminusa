import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/app_failure.dart';
import '../models/user_profile.dart';
import '../models/user_role.dart';
import '../services/supabase_service.dart';

/// Hasil pendaftaran akun baru.
class SignUpResult {
  const SignUpResult({
    required this.profile,
    required this.requiresEmailConfirmation,
  });

  final UserProfile profile;

  /// `true` bila proyek Supabase mewajibkan konfirmasi email sebelum login.
  final bool requiresEmailConfirmation;
}

/// Satu-satunya lapisan yang berbicara dengan Supabase Auth dan tabel profil.
///
/// Layar dan provider tidak menyentuh paket Supabase langsung. Semua error
/// teknis diubah menjadi [AppFailure] berbahasa Indonesia agar aman ditampilkan.
///
/// Skema yang diharapkan (lihat `docs/ARCHITECTURE.md`, milik T02):
/// tabel `profiles` dengan kolom `id` (uuid, sama dengan auth.users.id),
/// `email`, `full_name`, `role`, `phone`, `photo_url`, `is_verified`,
/// `created_at`. Bila tabel belum ada, aplikasi tetap bisa login memakai
/// metadata dari Supabase Auth.
class AuthRepository {
  AuthRepository({SupabaseClient? client}) : _clientOverride = client;

  final SupabaseClient? _clientOverride;

  static const String profilesTable = 'profiles';

  SupabaseClient get _client =>
      _clientOverride ?? SupabaseService.instance.client;

  /// `true` bila klien Supabase siap dipakai.
  bool get isAvailable =>
      _clientOverride != null || SupabaseService.instance.isConfigured;

  /// Mendaftarkan akun baru lalu menyimpan profil dan perannya.
  Future<SignUpResult> signUp({
    required String fullName,
    required String email,
    required String password,
    required UserRole role,
  }) async {
    final cleanName = fullName.trim();
    final cleanEmail = email.trim().toLowerCase();

    try {
      final response = await _client.auth.signUp(
        email: cleanEmail,
        password: password,
        data: <String, dynamic>{
          'full_name': cleanName,
          'role': role.dbValue,
        },
      );

      final user = response.user;
      if (user == null) {
        throw const AppFailure(
          'Pendaftaran gagal. Coba lagi beberapa saat lagi.',
          code: 'auth_user_null',
        );
      }

      final profile = _profileFromUser(
        user,
        fallbackName: cleanName,
        fallbackRole: role,
      );

      // Tanpa sesi berarti Supabase meminta konfirmasi email dulu. Profil tetap
      // dicoba disimpan bila kebijakan RLS mengizinkan.
      if (response.session != null) {
        await _saveProfile(profile);
      }

      return SignUpResult(
        profile: profile,
        requiresEmailConfirmation: response.session == null,
      );
    } on AppFailure {
      rethrow;
    } catch (error) {
      throw _failureFrom(error, action: 'Pendaftaran gagal');
    }
  }

  /// Masuk dengan email dan kata sandi.
  Future<UserProfile> signIn({
    required String email,
    required String password,
  }) async {
    try {
      final response = await _client.auth.signInWithPassword(
        email: email.trim().toLowerCase(),
        password: password,
      );

      final user = response.user;
      if (user == null) {
        throw const AppFailure(
          'Masuk gagal. Periksa email dan kata sandi, lalu coba lagi.',
          code: 'auth_user_null',
        );
      }

      final stored = await _fetchProfile(user.id);
      return stored ?? _profileFromUser(user);
    } on AppFailure {
      rethrow;
    } catch (error) {
      throw _failureFrom(error, action: 'Masuk gagal');
    }
  }

  /// Mengakhiri sesi di perangkat ini.
  Future<void> signOut() async {
    try {
      await _client.auth.signOut();
    } catch (error) {
      throw _failureFrom(error, action: 'Gagal keluar');
    }
  }

  /// Mengambil profil pengguna dari sesi tersimpan.
  ///
  /// Mengembalikan `null` bila belum ada sesi aktif. Dipakai saat aplikasi
  /// dibuka ulang agar pengguna tidak perlu login lagi.
  Future<UserProfile?> currentProfile() async {
    final user = _client.auth.currentUser;
    if (user == null) return null;

    final stored = await _fetchProfile(user.id);
    return stored ?? _profileFromUser(user);
  }

  /// Menyimpan profil ke tabel `profiles` (dipakai saat daftar dan T07 nanti).
  ///
  /// Bila tabel belum ada atau RLS menolak, kegagalan dicatat di log dan tidak
  /// membatalkan pendaftaran yang sudah berhasil di Supabase Auth.
  Future<bool> saveProfile(UserProfile profile) async {
    return _saveProfile(profile);
  }

  /// Mengubah peran pengguna, misalnya saat pindah dari orang tua ke pengajar.
  Future<void> updateRole({
    required String userId,
    required UserRole role,
  }) async {
    try {
      await _client
          .from(profilesTable)
          .update(<String, dynamic>{'role': role.dbValue}).eq('id', userId);
    } catch (error) {
      throw _failureFrom(error, action: 'Gagal menyimpan peran');
    }
  }

  Future<UserProfile?> _fetchProfile(String userId) async {
    try {
      final row = await _client
          .from(profilesTable)
          .select()
          .eq('id', userId)
          .maybeSingle();
      if (row == null) return null;
      return UserProfile.fromMap(Map<String, dynamic>.from(row));
    } catch (error) {
      // Tabel profil mungkin belum dibuat (T02) atau RLS belum siap. Login
      // tetap jalan memakai metadata Auth.
      debugPrint('AuthRepository: profil belum bisa dibaca ($error)');
      return null;
    }
  }

  Future<bool> _saveProfile(UserProfile profile) async {
    try {
      await _client.from(profilesTable).upsert(
        <String, dynamic>{
          'id': profile.id,
          'email': profile.email,
          'full_name': profile.fullName,
          'role': profile.role.dbValue,
          'updated_at': DateTime.now().toUtc().toIso8601String(),
        },
        onConflict: 'id',
      );
      return true;
    } catch (error) {
      debugPrint('AuthRepository: profil gagal disimpan ($error)');
      return false;
    }
  }

  UserProfile _profileFromUser(
    User user, {
    String? fallbackName,
    UserRole? fallbackRole,
  }) {
    final metadata = user.userMetadata ?? const <String, dynamic>{};
    final name = (metadata['full_name'] ??
            metadata['name'] ??
            fallbackName ??
            '')
        .toString()
        .trim();
    final email = user.email ?? '';

    return UserProfile(
      id: user.id,
      email: email,
      fullName: name.isEmpty ? email : name,
      role: metadata['role'] != null
          ? UserRole.fromDbValue(metadata['role'])
          : (fallbackRole ?? UserRole.orangTua),
      createdAt: DateTime.tryParse(user.createdAt),
    );
  }

  /// Menerjemahkan error teknis menjadi pesan yang bisa dimengerti pengguna.
  AppFailure _failureFrom(Object error, {required String action}) {
    if (error is AppFailure) return error;

    if (error is AuthException) {
      final code = (error.code ?? '').toLowerCase();
      final mapped = _messageForAuthCode(code);
      if (mapped != null) return AppFailure(mapped, code: code);

      if (error.statusCode == '429') {
        return const AppFailure(
          'Terlalu banyak percobaan. Tunggu beberapa menit lalu coba lagi.',
          code: 'too_many_requests',
        );
      }
      if (error is AuthRetryableFetchException || error is SocketException) {
        return const AppFailure(
          'Tidak ada koneksi internet. Periksa jaringan lalu coba lagi.',
          code: 'network',
        );
      }
      return AppFailure('$action: ${error.message}', code: code.isEmpty ? null : code);
    }

    if (error is PostgrestException) {
      return AppFailure(
        'Data akun gagal diproses di server (${error.code ?? 'tanpa kode'}). '
        'Coba lagi atau hubungi admin.',
        code: error.code,
      );
    }

    if (error is SocketException) {
      return const AppFailure(
        'Tidak ada koneksi internet. Periksa jaringan lalu coba lagi.',
        code: 'network',
      );
    }

    debugPrint('AuthRepository: error tak terduga ($error)');
    return AppFailure(
      '$action. Coba lagi beberapa saat lagi.',
      code: 'unexpected',
    );
  }

  String? _messageForAuthCode(String code) {
    switch (code) {
      case 'invalid_credentials':
        return 'Email atau kata sandi salah. Periksa kembali.';
      case 'email_not_confirmed':
        return 'Email belum dikonfirmasi. Buka tautan konfirmasi di kotak masuk email Anda.';
      case 'user_already_exists':
      case 'email_exists':
        return 'Email ini sudah terdaftar. Silakan masuk.';
      case 'weak_password':
        return 'Kata sandi terlalu lemah. Gunakan minimal 6 karakter.';
      case 'email_address_invalid':
        return 'Format email tidak valid. Periksa kembali.';
      case 'over_email_send_rate_limit':
      case 'over_request_rate_limit':
        return 'Terlalu banyak percobaan. Tunggu beberapa menit lalu coba lagi.';
      case 'signup_disabled':
        return 'Pendaftaran akun sedang dimatikan di server. Hubungi admin.';
      case 'session_not_found':
        return 'Sesi sudah berakhir. Silakan masuk lagi.';
      default:
        return null;
    }
  }
}
