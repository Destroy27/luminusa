import 'account_status.dart';
import 'user_profile.dart';
import 'user_role.dart';

/// Satu pengguna di layar Pengguna admin, lengkap dengan ringkasan performa.
///
/// Bentuk datanya mengikuti satu baris hasil fungsi `admin_list_users` di
/// `supabase/010_admin_users_management.sql`.
class AdminUserSummary {
  const AdminUserSummary({
    required this.id,
    required this.fullName,
    required this.email,
    required this.role,
    this.accountStatus = AccountStatus.active,
    this.phone,
    this.photoUrl,
    this.isVerified = false,
    this.statusReason,
    this.statusChangedAt,
    this.joinedAt,
    this.totalBookingsAsParent = 0,
    this.totalBookingsAsTeacher = 0,
    this.completedBookingsAsTeacher = 0,
    this.avgRatingAsTeacher,
    this.reviewCountAsTeacher = 0,
    this.reviewCountGivenAsParent = 0,
  });

  final String id;
  final String fullName;
  final String email;
  final UserRole role;
  final String? phone;
  final String? photoUrl;

  /// Status verifikasi pengajar.
  final bool isVerified;

  /// Status akun: aktif, suspend, atau blacklist.
  final AccountStatus accountStatus;

  /// Alasan admin terakhir kali mengubah status akun ini.
  final String? statusReason;

  /// Waktu status akun terakhir diubah admin.
  final DateTime? statusChangedAt;

  /// Waktu akun dibuat.
  final DateTime? joinedAt;

  /// Jumlah pesanan yang dibuat sebagai orang tua.
  final int totalBookingsAsParent;

  /// Jumlah pesanan yang diterima sebagai pengajar.
  final int totalBookingsAsTeacher;

  /// Jumlah pesanan pengajar yang berstatus selesai.
  final int completedBookingsAsTeacher;

  /// Rata-rata rating pengajar, skala 1 sampai 5. `null` bila belum ada ulasan.
  final double? avgRatingAsTeacher;

  /// Jumlah ulasan yang diterima sebagai pengajar.
  final int reviewCountAsTeacher;

  /// Jumlah ulasan yang ditulis sebagai orang tua.
  final int reviewCountGivenAsParent;

  /// Membaca satu baris hasil `admin_list_users` menjadi model.
  factory AdminUserSummary.fromMap(Map<String, dynamic> map) {
    final profile = UserProfile.fromMap({
      ...map,
      // Fungsi admin menamai kolom tanggal `joined_at`.
      'created_at': map['created_at'] ?? map['joined_at'],
    });

    return AdminUserSummary(
      id: profile.id,
      fullName: profile.fullName,
      email: profile.email,
      role: profile.role,
      phone: profile.phone,
      photoUrl: profile.photoUrl,
      isVerified: profile.isVerified,
      joinedAt: profile.createdAt,
      accountStatus: AccountStatus.fromDbValue(map['account_status']),
      statusReason: _nullableString(map['status_reason']),
      statusChangedAt: _parseDate(map['status_changed_at']),
      totalBookingsAsParent: _int(map['total_bookings_as_parent']),
      totalBookingsAsTeacher: _int(map['total_bookings_as_teacher']),
      completedBookingsAsTeacher: _int(map['completed_bookings_as_teacher']),
      avgRatingAsTeacher: _nullableDouble(map['avg_rating_as_teacher']),
      reviewCountAsTeacher: _int(map['review_count_as_teacher']),
      reviewCountGivenAsParent: _int(map['review_count_given_as_parent']),
    );
  }

  /// [clearStatusReason] menghapus alasan lama, misalnya saat akun diaktifkan
  /// kembali tanpa alasan baru.
  AdminUserSummary copyWith({
    AccountStatus? accountStatus,
    String? statusReason,
    DateTime? statusChangedAt,
    bool clearStatusReason = false,
  }) {
    return AdminUserSummary(
      id: id,
      fullName: fullName,
      email: email,
      role: role,
      phone: phone,
      photoUrl: photoUrl,
      isVerified: isVerified,
      accountStatus: accountStatus ?? this.accountStatus,
      statusReason: clearStatusReason
          ? null
          : (statusReason ?? this.statusReason),
      statusChangedAt: statusChangedAt ?? this.statusChangedAt,
      joinedAt: joinedAt,
      totalBookingsAsParent: totalBookingsAsParent,
      totalBookingsAsTeacher: totalBookingsAsTeacher,
      completedBookingsAsTeacher: completedBookingsAsTeacher,
      avgRatingAsTeacher: avgRatingAsTeacher,
      reviewCountAsTeacher: reviewCountAsTeacher,
      reviewCountGivenAsParent: reviewCountGivenAsParent,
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
    final rating = avgRatingAsTeacher;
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

  static int _int(Object? value) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    return int.tryParse(value?.toString() ?? '') ?? 0;
  }

  static double? _nullableDouble(Object? value) {
    if (value == null) return null;
    if (value is num) return value.toDouble();
    return double.tryParse(value.toString());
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
