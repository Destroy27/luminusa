import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/app_failure.dart';
import '../models/user_profile.dart';
import '../services/supabase_service.dart';

/// Akses data profil pengguna (Slice A).
///
/// T07: menyimpan profil pengajar (bio, mapel, tarif, lokasi).
/// T08: upload foto KTM ke Supabase Storage.
/// T09: daftar pengajar menunggu verifikasi dan setujui/tolak.
class ProfileRepository {
  ProfileRepository({SupabaseClient? client}) : _clientOverride = client;

  final SupabaseClient? _clientOverride;
  static const String profilesTable = 'profiles';
  static const String verificationBucket = 'verification-docs';

  SupabaseClient get _client =>
      _clientOverride ?? SupabaseService.instance.client;

  Future<UserProfile> updateTeacherProfile(UserProfile profile) async {
    try {
      final row = await _client
          .from(profilesTable)
          .update(profile.toTeacherProfileMap())
          .eq('id', profile.id)
          .select()
          .maybeSingle();

      if (row == null) {
        // RLS bisa mengembalikan null bila baris belum ada; coba upsert minimal.
        await _client.from(profilesTable).upsert(<String, dynamic>{
          'id': profile.id,
          'email': profile.email,
          ...profile.toTeacherProfileMap(),
        }, onConflict: 'id');
        final refetched = await _client
            .from(profilesTable)
            .select()
            .eq('id', profile.id)
            .maybeSingle();
        if (refetched == null) return profile;
        return UserProfile.fromMap(Map<String, dynamic>.from(refetched));
      }
      return UserProfile.fromMap(Map<String, dynamic>.from(row));
    } catch (error) {
      throw _failureFrom(error);
    }
  }

  /// Upload foto KTM dan simpan URL-nya ke profil (T08).
  Future<UserProfile> uploadKtm({
    required UserProfile profile,
    required XFile file,
  }) async {
    try {
      final bytes = await file.readAsBytes();
      final ext = _extension(file.path);
      final path =
          '${profile.id}/ktm_${DateTime.now().millisecondsSinceEpoch}$ext';

      await _client.storage.from(verificationBucket).uploadBinary(
            path,
            bytes,
            fileOptions: FileOptions(
              upsert: true,
              contentType: _contentType(ext),
            ),
          );

      final publicUrl =
          _client.storage.from(verificationBucket).getPublicUrl(path);

      final row = await _client
          .from(profilesTable)
          .update(<String, dynamic>{
            'ktm_url': publicUrl,
            'updated_at': DateTime.now().toUtc().toIso8601String(),
          })
          .eq('id', profile.id)
          .select()
          .maybeSingle();

      if (row == null) {
        return profile.copyWith(ktmUrl: publicUrl);
      }
      return UserProfile.fromMap(Map<String, dynamic>.from(row));
    } catch (error) {
      throw _failureFrom(error);
    }
  }

  /// Ambil daftar pengajar yang belum diverifikasi (T09, admin).
  Future<List<UserProfile>> fetchPendingTeachers() async {
    try {
      final rows = await _client
          .from(profilesTable)
          .select()
          .eq('role', 'pengajar')
          .order('created_at', ascending: false);
      final list = (rows as List)
          .map((row) => UserProfile.fromMap(Map<String, dynamic>.from(row as Map)))
          .where((p) => !p.isVerified)
          .toList();
      return list;
    } catch (error) {
      throw _failureFrom(error);
    }
  }

  /// Setujui atau tolak verifikasi pengajar (T09, admin).
  Future<void> setTeacherVerification({
    required String userId,
    required bool verified,
  }) async {
    try {
      await _client.from(profilesTable).update(<String, dynamic>{
        'is_verified': verified,
        'updated_at': DateTime.now().toUtc().toIso8601String(),
      }).eq('id', userId);
    } catch (error) {
      throw _failureFrom(error);
    }
  }

  String _extension(String path) {
    final lower = path.toLowerCase();
    if (lower.endsWith('.png')) return '.png';
    if (lower.endsWith('.webp')) return '.webp';
    return '.jpg';
  }

  String _contentType(String ext) {
    switch (ext) {
      case '.png':
        return 'image/png';
      case '.webp':
        return 'image/webp';
      default:
        return 'image/jpeg';
    }
  }

  AppFailure _failureFrom(Object error) {
    if (error is AppFailure) return error;
    if (error is PostgrestException) {
      debugPrint('ProfileRepository: ${error.message} (${error.code})');
      final code = (error.code ?? '').toLowerCase();
      if (code == '42501') {
        return const AppFailure(
          'Akses ditolak. Pastikan Anda sudah masuk dan kebijakan database sudah dipasang.',
          code: 'forbidden',
        );
      }
      if (code == '42703') {
        return const AppFailure(
          'Kolom profil belum ada di database. Jalankan skrip SQL terbaru di Supabase lalu coba lagi.',
          code: 'missing_column',
        );
      }
      return AppFailure(
        'Profil gagal disimpan. Coba lagi. (${error.message})',
        code: error.code,
      );
    }
    if (error is StorageException) {
      debugPrint('ProfileRepository storage: ${error.message} (${error.statusCode})');
      return AppFailure(
        'Upload foto gagal. Pastikan bucket "verification-docs" ada di Supabase Storage. (${error.message})',
        code: error.statusCode,
      );
    }
    if (error is FileSystemException) {
      return const AppFailure('File foto tidak bisa dibaca. Coba pilih foto lain.');
    }
    debugPrint('ProfileRepository: error tak terduga ($error)');
    return const AppFailure(
      'Profil gagal disimpan. Periksa koneksi lalu coba lagi.',
      code: 'unexpected',
    );
  }
}
