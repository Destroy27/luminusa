/// Status pesanan sesi; [value] sama dengan isi kolom `status` di database.
enum BookingStatus {
  menunggu('menunggu', 'Menunggu'),
  diterima('diterima', 'Diterima'),
  ditolak('ditolak', 'Ditolak'),
  selesai('selesai', 'Selesai'),
  batal('batal', 'Batal');

  const BookingStatus(this.value, this.label);

  final String value;
  final String label;

  static BookingStatus fromValue(String value) {
    return values.firstWhere(
      (status) => status.value == value,
      orElse: () => throw FormatException('Status tidak dikenal: $value'),
    );
  }
}

/// Pesanan sesi belajar (T16).
class Booking {
  const Booking({
    required this.id,
    required this.parentId,
    required this.teacherId,
    required this.subject,
    required this.scheduledAt,
    required this.endAt,
    required this.status,
    this.notes,
  });

  final String id;
  final String parentId;
  final String teacherId;
  final String subject;

  /// Jadwal sesi dalam waktu lokal HP.
  final DateTime scheduledAt;

  /// Jam selesai sesi dalam waktu lokal HP.
  final DateTime endAt;
  final BookingStatus status;
  final String? notes;

  factory Booking.fromMap(Map<String, dynamic> map) {
    return Booking(
      id: map['id'].toString(),
      parentId: map['parent_id'] as String,
      teacherId: map['teacher_id'] as String,
      subject: map['subject'] as String,
      scheduledAt: DateTime.parse(map['scheduled_at'] as String).toLocal(),
      endAt: DateTime.parse(map['end_at'] as String).toLocal(),
      status: BookingStatus.fromValue(map['status'] as String),
      notes: map['notes'] as String?,
    );
  }
}
