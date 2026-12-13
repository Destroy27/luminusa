import 'user_role.dart';

/// Data profil pengguna yang dipakai di seluruh aplikasi.
///
/// Model ini sengaja tidak bergantung pada paket Supabase, jadi layar dan
/// provider tidak perlu tahu bentuk mentah data dari server. Konversi dari
/// `User` Supabase dilakukan di `AuthRepository`.
///
/// Kolom tabel `profiles` yang dipakai: `id`, `email`, `full_name`, `role`,
/// `phone`, `photo_url`, `is_verified`, `created_at`.
class UserProfile {
  const UserProfile({
    required this.id,
    required this.email,
    required this.fullName,
    required this.role,
    this.phone,
    this.photoUrl,
    this.isVerified = false,
    this.createdAt,
  });

  final String id;
  final String email;
  final String fullName;
  final UserRole role;
  final String? phone;
  final String? photoUrl;

  /// Status verifikasi pengajar; orang tua selalu `false` dan tidak dipakai.
  final bool isVerified;

  final DateTime? createdAt;

  /// Nama depan untuk sapaan singkat, misalnya "Halo, Pasek".
  String get firstName {
    final parts = fullName.trim().split(RegExp(r'\s+'));
    return parts.isEmpty || parts.first.isEmpty ? fullName : parts.first;
  }

  /// Inisial maksimal dua huruf untuk avatar.
  String get initials {
    final parts = fullName
        .trim()
        .split(RegExp(r'\s+'))
        .where((part) => part.isNotEmpty)
        .toList();
    if (parts.isEmpty) return '?';
    if (parts.length == 1) {
      return parts.first.substring(0, 1).toUpperCase();
    }
    return '${parts.first.substring(0, 1)}${parts.last.substring(0, 1)}'
        .toUpperCase();
  }

  /// Membaca satu baris tabel `profiles` (atau metadata Auth) menjadi model.
  ///
  /// Nama kolom dibuat toleran terhadap camelCase dan snake_case agar model
  /// tetap jalan bila skema akhir memakai penamaan berbeda.
  factory UserProfile.fromMap(
    Map<String, dynamic> map, {
    String fallbackId = '',
    String fallbackEmail = '',
  }) {
    final id = (map['id'] ?? fallbackId).toString();
    final email = (map['email'] ?? fallbackEmail).toString();
    final name = (map['full_name'] ?? map['fullName'] ?? '').toString().trim();

    return UserProfile(
      id: id,
      email: email,
      fullName: name.isEmpty ? email : name,
      role: UserRole.fromDbValue(map['role']),
      phone: _nullableString(map['phone']),
      photoUrl: _nullableString(map['photo_url'] ?? map['photoUrl']),
      isVerified: map['is_verified'] == true || map['isVerified'] == true,
      createdAt: _parseDate(map['created_at'] ?? map['createdAt']),
    );
  }

  Map<String, dynamic> toMap() {
    return <String, dynamic>{
      'id': id,
      'email': email,
      'full_name': fullName,
      'role': role.dbValue,
      'phone': phone,
      'photo_url': photoUrl,
      'is_verified': isVerified,
    };
  }

  UserProfile copyWith({
    String? email,
    String? fullName,
    UserRole? role,
    String? phone,
    String? photoUrl,
    bool? isVerified,
  }) {
    return UserProfile(
      id: id,
      email: email ?? this.email,
      fullName: fullName ?? this.fullName,
      role: role ?? this.role,
      phone: phone ?? this.phone,
      photoUrl: photoUrl ?? this.photoUrl,
      isVerified: isVerified ?? this.isVerified,
      createdAt: createdAt,
    );
  }

  static String? _nullableString(Object? value) {
    final text = value?.toString().trim() ?? '';
    return text.isEmpty ? null : text;
  }

  static DateTime? _parseDate(Object? value) {
    if (value == null) return null;
    return DateTime.tryParse(value.toString());
  }
}
