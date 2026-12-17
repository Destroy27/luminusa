/// Laporan perkembangan belajar untuk satu sesi yang selesai.
///
/// Model ini tidak bergantung pada Supabase. Pemetaan kolom database dilakukan
/// melalui [fromMap] dan [toInsertMap].
class Report {
  const Report({
    this.id,
    required this.bookingId,
    required this.parentId,
    required this.teacherId,
    required this.summary,
    this.progress,
    this.createdAt,
    this.updatedAt,
  });

  final String? id;
  final String bookingId;
  final String parentId;
  final String teacherId;
  final String summary;
  final String? progress;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  factory Report.fromMap(Map<String, dynamic> map) {
    return Report(
      id: _optionalString(map['id']),
      bookingId: _requiredString(map, 'booking_id'),
      parentId: _requiredString(map, 'parent_id'),
      teacherId: _requiredString(map, 'teacher_id'),
      summary: _requiredString(map, 'summary'),
      progress: _optionalString(map['progress']),
      createdAt: _optionalDateTime(map['created_at'], 'created_at'),
      updatedAt: _optionalDateTime(map['updated_at'], 'updated_at'),
    );
  }

  /// Kolom yang boleh dikirim ketika membuat laporan baru.
  ///
  /// ID dan timestamp dikelola database; nilai `null` untuk `progress` tetap
  /// sah sesuai skema tabel.
  Map<String, dynamic> toInsertMap() {
    return <String, dynamic>{
      'booking_id': bookingId,
      'parent_id': parentId,
      'teacher_id': teacherId,
      'summary': summary,
      'progress': progress,
    };
  }

  static String _requiredString(Map<String, dynamic> map, String key) {
    final value = map[key];
    if (value is String && value.trim().isNotEmpty) return value;
    throw FormatException('Kolom laporan "$key" kosong atau tidak valid.');
  }

  static String? _optionalString(Object? value) {
    if (value == null) return null;
    if (value is String) return value;
    throw const FormatException('Kolom teks laporan tidak valid.');
  }

  static DateTime? _optionalDateTime(Object? value, String key) {
    if (value == null) return null;
    if (value is DateTime) return value;
    if (value is String) {
      final parsed = DateTime.tryParse(value);
      if (parsed != null) return parsed;
    }
    throw FormatException('Kolom laporan "$key" bukan tanggal yang valid.');
  }
}
