/// Pengajar terverifikasi yang boleh ditampilkan di hasil pencarian.
///
/// Model ini memakai kolom publik dari view `verified_teachers` dan tidak
/// bergantung pada paket Supabase.
class Teacher {
  const Teacher({
    required this.id,
    required this.fullName,
    required this.subjects,
    this.photoUrl,
    this.bio,
    this.hourlyRate,
    this.locationName,
    this.latitude,
    this.longitude,
  });

  final String id;
  final String fullName;
  final List<String> subjects;
  final String? photoUrl;
  final String? bio;
  final int? hourlyRate;
  final String? locationName;
  final double? latitude;
  final double? longitude;

  factory Teacher.fromMap(Map<String, dynamic> map) {
    return Teacher(
      id: map['id']?.toString() ?? '',
      fullName: map['full_name']?.toString() ?? '',
      subjects: _stringList(map['subjects']),
      photoUrl: _nullableString(map['photo_url']),
      bio: _nullableString(map['bio']),
      hourlyRate: _nullableInt(map['hourly_rate']),
      locationName: _nullableString(map['location_name']),
      latitude: _nullableDouble(map['latitude']),
      longitude: _nullableDouble(map['longitude']),
    );
  }

  static List<String> _stringList(Object? value) {
    if (value is! List) return const <String>[];
    return value
        .map((item) => item?.toString().trim() ?? '')
        .where((item) => item.isNotEmpty)
        .toList(growable: false);
  }

  static String? _nullableString(Object? value) {
    final text = value?.toString().trim() ?? '';
    return text.isEmpty ? null : text;
  }

  static int? _nullableInt(Object? value) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    return int.tryParse(value?.toString() ?? '');
  }

  static double? _nullableDouble(Object? value) {
    if (value is double) return value;
    if (value is num) return value.toDouble();
    return double.tryParse(value?.toString() ?? '');
  }
}
