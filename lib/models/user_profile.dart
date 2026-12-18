import 'user_role.dart';

/// Data profil pengguna yang dipakai di seluruh aplikasi.
///
/// Model ini sengaja tidak bergantung pada paket Supabase, jadi layar dan
/// provider tidak perlu tahu bentuk mentah data dari server. Konversi dari
/// `User` Supabase dilakukan di `AuthRepository`.
///
/// Kolom tabel `profiles` yang dipakai: `id`, `email`, `full_name`, `role`,
/// `phone`, `photo_url`, `is_verified`, `bio`, `subjects`, `hourly_rate`,
/// `location_name`, `latitude`, `longitude`, `created_at`.
class UserProfile {
  const UserProfile({
    required this.id,
    required this.email,
    required this.fullName,
    required this.role,
    this.phone,
    this.photoUrl,
    this.isVerified = false,
    this.ktmUrl,
    this.bio,
    this.subjects = const <String>[],
    this.hourlyRate,
    this.locationName,
    this.latitude,
    this.longitude,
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

  /// URL foto KTM untuk verifikasi (T08).
  final String? ktmUrl;

  /// Bio singkat pengajar (T07).
  final String? bio;

  /// Mata pelajaran yang diajarkan (T07).
  final List<String> subjects;

  /// Tarif per sesi/jam dalam rupiah (T07).
  final int? hourlyRate;

  /// Nama area/lokasi pengajar (T07).
  final String? locationName;

  final double? latitude;
  final double? longitude;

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

  bool get hasTeacherProfile =>
      (bio != null && bio!.trim().isNotEmpty) ||
      subjects.isNotEmpty ||
      hourlyRate != null ||
      (locationName != null && locationName!.trim().isNotEmpty);

  String get subjectsLabel => subjects.isEmpty ? '-' : subjects.join(', ');

  String get hourlyRateLabel {
    if (hourlyRate == null) return '-';
    // Format sederhana tanpa paket intl.
    final digits = hourlyRate.toString();
    final buffer = StringBuffer();
    for (var i = 0; i < digits.length; i++) {
      final fromEnd = digits.length - i;
      buffer.write(digits[i]);
      if (fromEnd > 1 && fromEnd % 3 == 1) buffer.write('.');
    }
    return 'Rp $buffer';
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
      ktmUrl: _nullableString(map['ktm_url'] ?? map['ktmUrl']),
      bio: _nullableString(map['bio']),
      subjects: _stringList(map['subjects']),
      hourlyRate: _nullableInt(map['hourly_rate'] ?? map['hourlyRate']),
      locationName: _nullableString(
        map['location_name'] ?? map['locationName'],
      ),
      latitude: _nullableDouble(map['latitude']),
      longitude: _nullableDouble(map['longitude']),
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
      'ktm_url': ktmUrl,
      'bio': bio,
      'subjects': subjects,
      'hourly_rate': hourlyRate,
      'location_name': locationName,
      'latitude': latitude,
      'longitude': longitude,
    };
  }

  /// Data yang boleh diubah pengajar dari form profil (T07).
  Map<String, dynamic> toTeacherProfileMap() {
    return <String, dynamic>{
      'full_name': fullName,
      'phone': phone,
      'bio': bio,
      'subjects': subjects,
      'hourly_rate': hourlyRate,
      'location_name': locationName,
      'latitude': latitude,
      'longitude': longitude,
      'updated_at': DateTime.now().toUtc().toIso8601String(),
    };
  }

  UserProfile copyWith({
    String? email,
    String? fullName,
    UserRole? role,
    String? phone,
    String? photoUrl,
    bool? isVerified,
    String? ktmUrl,
    String? bio,
    List<String>? subjects,
    int? hourlyRate,
    String? locationName,
    double? latitude,
    double? longitude,
  }) {
    return UserProfile(
      id: id,
      email: email ?? this.email,
      fullName: fullName ?? this.fullName,
      role: role ?? this.role,
      phone: phone ?? this.phone,
      photoUrl: photoUrl ?? this.photoUrl,
      isVerified: isVerified ?? this.isVerified,
      ktmUrl: ktmUrl ?? this.ktmUrl,
      bio: bio ?? this.bio,
      subjects: subjects ?? this.subjects,
      hourlyRate: hourlyRate ?? this.hourlyRate,
      locationName: locationName ?? this.locationName,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      createdAt: createdAt,
    );
  }

  static String? _nullableString(Object? value) {
    final text = value?.toString().trim() ?? '';
    return text.isEmpty ? null : text;
  }

  static int? _nullableInt(Object? value) {
    if (value == null) return null;
    if (value is int) return value;
    return int.tryParse(value.toString().replaceAll(RegExp(r'[^0-9-]'), ''));
  }

  static double? _nullableDouble(Object? value) {
    if (value == null) return null;
    if (value is double) return value;
    if (value is num) return value.toDouble();
    return double.tryParse(value.toString());
  }

  static List<String> _stringList(Object? value) {
    if (value is List) {
      return value
          .map((item) => item.toString().trim())
          .where((item) => item.isNotEmpty)
          .toList();
    }
    if (value is String && value.trim().isNotEmpty) {
      // Fallback bila kolom disimpan sebagai teks dipisah koma.
      return value
          .split(',')
          .map((item) => item.trim())
          .where((item) => item.isNotEmpty)
          .toList();
    }
    return const <String>[];
  }

  static DateTime? _parseDate(Object? value) {
    if (value == null) return null;
    return DateTime.tryParse(value.toString());
  }
}
