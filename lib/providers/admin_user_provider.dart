import 'package:flutter/foundation.dart';

import '../models/account_status.dart';
import '../models/admin_user_summary.dart';
import '../models/app_failure.dart';
import '../repositories/admin_user_repository.dart';

/// Status pemuatan daftar pengguna.
enum UsersLoadStatus { idle, loading, ready, failed }

/// Menyimpan daftar pengguna dan status akun untuk layar Pengguna admin.
///
/// Screen hanya membaca state dari provider ini dan meneruskan aksi pengguna
/// (pola Screen - Provider - Repository).
class AdminUserProvider extends ChangeNotifier {
  AdminUserProvider({required this.repository});

  final AdminUserRepository repository;

  List<AdminUserSummary> _users = const <AdminUserSummary>[];
  UsersLoadStatus _status = UsersLoadStatus.idle;
  String? _errorMessage;
  String? _noticeMessage;

  /// ID pengguna yang statusnya sedang diubah.
  String? _processingUserId;

  List<AdminUserSummary> get users => _users;
  UsersLoadStatus get status => _status;
  bool get isLoading => _status == UsersLoadStatus.loading;
  bool get hasFailed => _status == UsersLoadStatus.failed;
  String? get errorMessage => _errorMessage;
  String? get noticeMessage => _noticeMessage;
  String? get processingUserId => _processingUserId;

  /// Memuat ulang daftar semua pengguna.
  Future<void> loadUsers() async {
    _status = UsersLoadStatus.loading;
    _errorMessage = null;
    _noticeMessage = null;
    notifyListeners();

    try {
      _users = await repository.fetchUsers();
      _status = UsersLoadStatus.ready;
    } on AppFailure catch (failure) {
      _errorMessage = failure.message;
      _status = UsersLoadStatus.failed;
    } catch (error) {
      debugPrint('AdminUserProvider: daftar pengguna gagal ($error)');
      _errorMessage = 'Daftar pengguna gagal dimuat. Coba lagi.';
      _status = UsersLoadStatus.failed;
    }
    notifyListeners();
  }

  /// Mengubah status akun satu pengguna. Mengembalikan `true` bila berhasil.
  Future<bool> setAccountStatus({
    required String userId,
    required AccountStatus status,
    String reason = '',
  }) async {
    if (_processingUserId != null) return false;

    _processingUserId = userId;
    _errorMessage = null;
    _noticeMessage = null;
    notifyListeners();

    try {
      await repository.setAccountStatus(
        userId: userId,
        status: status,
        reason: reason,
      );
      final trimmedReason = reason.trim();
      _users = [
        for (final user in _users)
          if (user.id == userId)
            user.copyWith(
              accountStatus: status,
              statusReason: trimmedReason,
              clearStatusReason: trimmedReason.isEmpty,
              statusChangedAt: DateTime.now(),
            )
          else
            user,
      ];
      _noticeMessage = switch (status) {
        AccountStatus.active => 'Akun berhasil diaktifkan kembali.',
        AccountStatus.suspended => 'Akun berhasil ditangguhkan (suspend).',
        AccountStatus.blacklisted => 'Akun berhasil masuk daftar hitam.',
      };
      return true;
    } on AppFailure catch (failure) {
      _errorMessage = failure.message;
      return false;
    } catch (error) {
      debugPrint('AdminUserProvider: ubah status akun gagal ($error)');
      _errorMessage = 'Status akun gagal diubah. Coba lagi.';
      return false;
    } finally {
      _processingUserId = null;
      notifyListeners();
    }
  }

  /// Menghapus pesan error atau pemberitahuan yang sudah dibaca.
  void clearMessages() {
    if (_errorMessage == null && _noticeMessage == null) return;
    _errorMessage = null;
    _noticeMessage = null;
    notifyListeners();
  }
}
