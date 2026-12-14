import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/app_failure.dart';
import '../models/user_profile.dart';
import '../services/supabase_service.dart';

/// Akses data profil pengguna (Slice A).
///
/// T07: menyimpan profil pengajar (bio, mapel, tarif, lokasi).
class ProfileRepository {
  ProfileRepository({SupabaseClient? client}) : _clientOverride = client;

  final SupabaseClient? _clientOverride;
  static const String profilesTable = 'profiles';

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
          'Kolom profil belum ada di database. Jalankan skrip SQL T07 di Supabase lalu coba lagi.',
          code: 'missing_column',
        );
      }
      return AppFailure(
        'Profil gagal disimpan. Coba lagi. (${error.message})',
        code: error.code,
      );
    }
    debugPrint('ProfileRepository: error tak terduga ($error)');
    return const AppFailure(
      'Profil gagal disimpan. Periksa koneksi lalu coba lagi.',
      code: 'unexpected',
    );
  }
}
