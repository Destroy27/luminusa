import 'account_status.dart';
import 'user_profile.dart';
import 'user_role.dart';

/// Satu pengguna di layar Pengguna admin, lengkap dengan ringkasan performa.
///
/// Data dasar (nama, email, peran, tanggal bergabung) berasal dari tabel
/// `profiles`. Status akun dan angka performa adalah kolom usulan yang masih
/// menunggu kontrak backend: `account_status`, `session_count`,
/// `booking_count`, `rating_average`, dan `rating_count`. Bila kolom itu belum
/// ada di server, status dibaca `active` dan angka performa bernilai `null`.
class AdminUserSummary {
  const AdminUserSummary({
    required this.id,
    required this.fullName,
    required this.email,
    required this.role,
    required this.accountStatus,
    this.isVerified = false,
    this.joinedAt,
    this.sessionCount,
    this.bookingCount,
    this.ratingAverage,
    this.ratingCount,
  });

  final String id;
  final String fullName;
  final String email;
  final UserRole role;

  /// Status akun: aktif, ditangguhkan, atau daftar hitam.
  final AccountStatus accountStatus;

  final bool isVerified;

  /// Waktu akun dibuat.
  final DateTime? joinedAt;

  /// Jumlah sesi yang sudah diselesaikan pengajar. `null` bila belum tersedia.
  final int? sessionCount;

  /// Jumlah pesanan yang pernah dibuat (orang tua) atau diterima (pengajar).
  final int? bookingCount;

  /// Rata-rata ulasan pengajar, skala 1 sampai 5.
  final double? ratingAverage;

  /// Jumlah ulasan yang masuk dalam rata-rata.
  final int? ratingCount;

  /// Membaca satu baris tabel `profiles` menjadi model. Nama kolom dibuat
  /// toleran terhadap camelCase dan snake_case, sama seperti [UserProfile].
  factory AdminUserSummary.fromMap(Map<String, dynamic> map) {
    final profile = UserProfile.fromMap(map);

    return AdminUserSummary(
      id: profile.id,
      fullName: profile.fullName,
      email: profile.email,
      role: profile.role,
      isVerified: profile.isVerified,
      joinedAt: profile.createdAt,
      accountStatus: AccountStatus.fromDbValue(
        map['account_status'] ?? map['accountStatus'],
      ),
      sessionCount: _nullableInt(
        map['session_count'] ?? map['sessionCount'],
      ),
      bookingCount: _nullableInt(
        map['booking_count'] ?? map['bookingCount'],
      ),
      ratingAverage: _nullableDouble(
        map['rating_average'] ?? map['ratingAverage'] ?? map['rating'],
      ),
      ratingCount: _nullableInt(map['rating_count'] ?? map['ratingCount']),
    );
  }

  AdminUserSummary copyWith({AccountStatus? accountStatus}) {
    return AdminUserSummary(
      id: id,
      fullName: fullName,
      email: email,
      role: role,
      isVerified: isVerified,
      joinedAt: joinedAt,
      sessionCount: sessionCount,
      bookingCount: bookingCount,
      ratingAverage: ratingAverage,
      ratingCount: ratingCount,
      accountStatus: accountStatus ?? this.accountStatus,
    );
  }

  /// Tanggal bergabung, misalnya "12 Des 2026". Format sederhana tanpa intl.
  String? get joinedLabel {
    final date = joinedAt;
    if (date == null) return null;
    return '${date.day} ${_monthNames[date.month - 1]} ${date.year}';
  }

  /// Rata-rata rating dengan koma desimal, misalnya "4,8".
  String? get ratingLabel {
    final rating = ratingAverage;
    if (rating == null) return null;
    return rating.toStringAsFixed(1).replaceFirst('.', ',');
  }

  static const List<String> _monthNames = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'Mei',
    'Jun',
    'Jul',
    'Agu',
    'Sep',
    'Okt',
    'Nov',
    'Des',
  ];

  static int? _nullableInt(Object? value) {
    if (value == null) return null;
    if (value is int) return value;
    if (value is num) return value.toInt();
    return int.tryParse(value.toString());
  }

  static double? _nullableDouble(Object? value) {
    if (value == null) return null;
    if (value is num) return value.toDouble();
    return double.tryParse(value.toString());
  }
}
