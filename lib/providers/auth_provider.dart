import 'package:flutter/foundation.dart';

import '../models/app_failure.dart';
import '../models/user_profile.dart';
import '../models/user_role.dart';
import '../repositories/auth_repository.dart';

import 'package:image_picker/image_picker.dart';

import '../repositories/profile_repository.dart';
import '../services/app_config.dart';

/// Status sesi pengguna di aplikasi.
enum AuthStatus {
  /// Sesi tersimpan sedang diperiksa saat aplikasi dibuka.
  checking,

  /// Belum masuk.
  signedOut,

  /// Sudah masuk dan profil tersedia.
  signedIn,
}

/// Menyimpan status login, profil aktif, dan pesan untuk layar.
///
/// Screen hanya membaca state dari provider ini dan meneruskan aksi pengguna;
/// tidak ada akses Supabase langsung dari UI (pola Screen - Provider -
/// Repository di README).
class AuthProvider extends ChangeNotifier {
  AuthProvider({
    required this.repository,
    required this.config,
    ProfileRepository? profileRepository,
  }) : profileRepository = profileRepository ?? ProfileRepository();

  final AuthRepository repository;
  final ProfileRepository profileRepository;
  final AppConfig config;

  AuthStatus _status = AuthStatus.checking;
  UserProfile? _profile;
  String? _errorMessage;
  String? _noticeMessage;
  bool _isBusy = false;

  AuthStatus get status => _status;
  UserProfile? get profile => _profile;
  String? get errorMessage => _errorMessage;
  String? get noticeMessage => _noticeMessage;
  bool get isBusy => _isBusy;
  bool get isSignedIn => _status == AuthStatus.signedIn && _profile != null;
  bool get isConfigured => repository.isAvailable;
  bool get hasSupabaseCredentials => config.hasSupabaseCredentials;

  /// Petunjuk pengisian kunci Supabase untuk banner di layar auth.
  String get setupHint => config.setupHint;

  /// Memeriksa sesi tersimpan saat aplikasi dibuka.
  Future<void> restoreSession() async {
    if (!isConfigured) {
      _status = AuthStatus.signedOut;
      notifyListeners();
      return;
    }

    try {
      final stored = await repository.currentProfile();
      _profile = stored;
      _status = stored == null ? AuthStatus.signedOut : AuthStatus.signedIn;
    } catch (error) {
      debugPrint('AuthProvider: gagal memulihkan sesi ($error)');
      _profile = null;
      _status = AuthStatus.signedOut;
    }
    notifyListeners();
  }

  /// Masuk dengan email dan kata sandi. Mengembalikan `true` bila berhasil.
  Future<bool> signIn({required String email, required String password}) async {
    if (_isBusy) return false;
    if (!_guardConfigured()) return false;

    _begin();
    try {
      final profile = await repository.signIn(email: email, password: password);
      _profile = profile;
      _status = AuthStatus.signedIn;
      _noticeMessage = null;
      return true;
    } on AppFailure catch (failure) {
      _errorMessage = failure.message;
      _status = AuthStatus.signedOut;
      return false;
    } catch (error) {
      debugPrint('AuthProvider: login gagal ($error)');
      _errorMessage = 'Masuk gagal. Coba lagi beberapa saat lagi.';
      _status = AuthStatus.signedOut;
      return false;
    } finally {
      _end();
    }
  }

  /// Mendaftar akun baru. Mengembalikan `true` bila akun berhasil dibuat.
  ///
  /// Bila Supabase mewajibkan konfirmasi email, pengguna tetap di layar auth
  /// dan mendapat pesan untuk membuka email.
  Future<bool> signUp({
    required String fullName,
    required String email,
    required String password,
    required UserRole role,
  }) async {
    if (_isBusy) return false;
    if (!_guardConfigured()) return false;

    _begin();
    try {
      final result = await repository.signUp(
        fullName: fullName,
        email: email,
        password: password,
        role: role,
      );

      if (result.requiresEmailConfirmation) {
        _profile = null;
        _status = AuthStatus.signedOut;
        _noticeMessage =
            'Akun berhasil dibuat. Cek email untuk konfirmasi, lalu masuk.';
        return true;
      }

      _profile = result.profile;
      _status = AuthStatus.signedIn;
      _noticeMessage = null;
      return true;
    } on AppFailure catch (failure) {
      _errorMessage = failure.message;
      _status = AuthStatus.signedOut;
      return false;
    } catch (error) {
      debugPrint('AuthProvider: daftar gagal ($error)');
      _errorMessage = 'Pendaftaran gagal. Coba lagi beberapa saat lagi.';
      _status = AuthStatus.signedOut;
      return false;
    } finally {
      _end();
    }
  }

  /// Keluar dari akun dan kembali ke layar masuk.
  Future<void> signOut() async {
    if (_isBusy) return;
    _begin();
    try {
      await repository.signOut();
    } on AppFailure catch (failure) {
      _errorMessage = failure.message;
    } catch (error) {
      debugPrint('AuthProvider: keluar gagal ($error)');
      _errorMessage = 'Gagal keluar. Coba lagi.';
    } finally {
      _profile = null;
      _status = AuthStatus.signedOut;
      _end();
    }
  }

  /// Menyimpan profil pengajar (T07). Mengembalikan `true` bila berhasil.
  Future<bool> saveTeacherProfile({
    required String fullName,
    required String phone,
    required String bio,
    required List<String> subjects,
    required int hourlyRate,
    required String locationName,
    double? latitude,
    double? longitude,
  }) async {
    final current = _profile;
    if (_isBusy || current == null) return false;
    if (!_guardConfigured()) return false;

    _begin();
    try {
      final updated = current.copyWith(
        fullName: fullName.trim(),
        phone: phone.trim().isEmpty ? null : phone.trim(),
        bio: bio.trim().isEmpty ? null : bio.trim(),
        subjects: subjects,
        hourlyRate: hourlyRate,
        locationName: locationName.trim().isEmpty ? null : locationName.trim(),
        latitude: latitude,
        longitude: longitude,
      );
      _profile = await profileRepository.updateTeacherProfile(updated);
      _noticeMessage = 'Profil pengajar berhasil disimpan.';
      return true;
    } on AppFailure catch (failure) {
      _errorMessage = failure.message;
      return false;
    } catch (error) {
      debugPrint('AuthProvider: simpan profil gagal ($error)');
      _errorMessage = 'Profil gagal disimpan. Coba lagi.';
      return false;
    } finally {
      _end();
    }
  }

  /// Upload foto KTM pengajar (T08).
  Future<bool> uploadKtm(XFile file) async {
    final current = _profile;
    if (_isBusy || current == null) return false;
    if (!_guardConfigured()) return false;
    _begin();
    try {
      _profile = await profileRepository.uploadKtm(
        profile: current,
        file: file,
      );
      _noticeMessage = 'Foto KTM berhasil diunggah. Menunggu verifikasi admin.';
      return true;
    } on AppFailure catch (failure) {
      _errorMessage = failure.message;
      return false;
    } catch (error) {
      debugPrint('AuthProvider: upload KTM gagal ()');
      _errorMessage = 'Upload KTM gagal. Coba lagi.';
      return false;
    } finally {
      _end();
    }
  }

  /// Daftar pengajar menunggu verifikasi (T09, admin).
  Future<List<UserProfile>> fetchPendingTeachers() async {
    return profileRepository.fetchPendingTeachers();
  }

  /// Setujui/tolak pengajar (T09, admin).
  Future<bool> verifyTeacher({
    required String userId,
    required bool verified,
  }) async {
    if (_isBusy) return false;
    if (!_guardConfigured()) return false;
    _begin();
    try {
      await profileRepository.setTeacherVerification(
        userId: userId,
        verified: verified,
      );
      _noticeMessage = verified
          ? 'Pengajar disetujui.'
          : 'Status verifikasi pengajar dibatalkan.';
      return true;
    } on AppFailure catch (failure) {
      _errorMessage = failure.message;
      return false;
    } catch (error) {
      debugPrint('AuthProvider: verifikasi gagal ()');
      _errorMessage = 'Gagal memperbarui status verifikasi.';
      return false;
    } finally {
      _end();
    }
  }

  /// Memuat ulang profil dari server.
  Future<void> refreshProfile() async {
    if (!isConfigured || _isBusy) return;
    try {
      final stored = await repository.currentProfile();
      if (stored != null) {
        _profile = stored;
        notifyListeners();
      }
    } catch (error) {
      debugPrint('AuthProvider: refresh profil gagal ($error)');
    }
  }

  /// Menghapus pesan error atau pemberitahuan yang sudah dibaca.
  void clearMessages() {
    if (_errorMessage == null && _noticeMessage == null) return;
    _errorMessage = null;
    _noticeMessage = null;
    notifyListeners();
  }

  bool _guardConfigured() {
    if (isConfigured) return true;
    _errorMessage = setupHint;
    notifyListeners();
    return false;
  }

  void _begin() {
    _isBusy = true;
    _errorMessage = null;
    _noticeMessage = null;
    notifyListeners();
  }

  void _end() {
    _isBusy = false;
    notifyListeners();
  }
}
