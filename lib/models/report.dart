import 'dart:convert';

/// Laporan perkembangan belajar untuk satu sesi yang selesai.
///
/// Model ini tidak bergantung pada Supabase. Pemetaan kolom database dilakukan
/// melalui [fromMap] dan [toInsertMap].
class Report {
  Report({
    this.id,
    required this.bookingId,
    required this.parentId,
    required this.teacherId,
    required this.material,
    required this.understandingLevel,
    this.notes,
    this.createdAt,
    this.updatedAt,
  }) {
    if (bookingId.trim().isEmpty) {
      throw ArgumentError.value(bookingId, 'bookingId', 'Tidak boleh kosong.');
    }

    if (parentId.trim().isEmpty) {
      throw ArgumentError.value(parentId, 'parentId', 'Tidak boleh kosong.');
    }
    if (teacherId.trim().isEmpty) {
      throw ArgumentError.value(teacherId, 'teacherId', 'Tidak boleh kosong.');
    }
    if (material.trim().isEmpty) {
      throw ArgumentError.value(material, 'material', 'Tidak boleh kosong.');
    }
    if (understandingLevel < 1 || understandingLevel > 5) {
      throw RangeError.range(understandingLevel, 1, 5, 'understandingLevel');
    }
  }

  final String? id;
  final String bookingId;
  final String parentId;
  final String teacherId;
  final String material;
  final int understandingLevel;
  final String? notes;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  factory Report.fromMap(Map<String, dynamic> map) {
    return Report(
      id: _optionalString(map['id']),
      bookingId: _requiredString(map, 'booking_id'),
      parentId: _requiredString(map, 'parent_id'),
      teacherId: _requiredString(map, 'teacher_id'),
      material: _requiredString(map, 'material'),
      understandingLevel: _requiredInt(map, 'understanding_level'),
      notes: _optionalString(map['notes']),
      createdAt: _optionalDateTime(map['created_at'], 'created_at'),
      updatedAt: _optionalDateTime(map['updated_at'], 'updated_at'),
    );
  }

  /// Kolom yang boleh dikirim ketika membuat laporan baru.
  ///
  /// ID dan timestamp dikelola database; `notes` boleh bernilai `null`.
  Map<String, dynamic> toInsertMap() {
    return <String, dynamic>{
      'booking_id': bookingId,
      'parent_id': parentId,
      'teacher_id': teacherId,
      'material': material,
      'understanding_level': understandingLevel,
      'notes': notes,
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

  static int _requiredInt(Map<String, dynamic> map, String key) {
    final value = map[key];
    if (value is int) return value;
    if (value is num && value == value.toInt()) return value.toInt();
    throw FormatException('Kolom laporan "$key" bukan bilangan bulat.');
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

/// Isian lokal laporan yang belum dikirim ke Supabase.
class ReportDraft {
  const ReportDraft({
    this.material = '',
    this.understandingLevel = 3,
    this.notes = '',
  });

  final String material;
  final int understandingLevel;
  final String notes;

  factory ReportDraft.fromJson(String source) {
    final decoded = jsonDecode(source);
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('Format draf laporan tidak valid.');
    }

    final material = decoded['material'];
    final understandingLevel = decoded['understanding_level'];
    final notes = decoded['notes'];
    if (material is! String ||
        understandingLevel is! int ||
        understandingLevel < 1 ||
        understandingLevel > 5 ||
        (notes != null && notes is! String)) {
      throw const FormatException('Isi draf laporan tidak valid.');
    }

    return ReportDraft(
      material: material,
      understandingLevel: understandingLevel,
      notes: notes is String ? notes : '',
    );
  }

  String toJson() => jsonEncode(<String, Object>{
    'material': material,
    'understanding_level': understandingLevel,
    'notes': notes,
  });
}
