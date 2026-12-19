class PracticeRecipient {
  const PracticeRecipient({
    required this.bookingId,
    required this.parentId,
    required this.parentName,
    required this.subject,
    required this.scheduledAt,
  });

  final String bookingId;
  final String parentId;
  final String parentName;
  final String subject;
  final DateTime scheduledAt;

  factory PracticeRecipient.fromMap(Map<String, dynamic> map) {
    return PracticeRecipient(
      bookingId: map['booking_id'] as String,
      parentId: map['parent_id'] as String,
      parentName: map['parent_name'] as String? ?? 'Orang tua',
      subject: map['subject'] as String,
      scheduledAt: DateTime.parse(map['scheduled_at'] as String).toLocal(),
    );
  }
}

class PracticeAssignmentSummary {
  const PracticeAssignmentSummary({
    required this.id,
    required this.title,
    required this.subject,
    required this.gradeLevel,
    required this.counterpartName,
    required this.createdAt,
    required this.attemptCount,
    this.latestScore,
    this.latestTotal,
    this.bestScore,
  });

  final String id;
  final String title;
  final String subject;
  final int gradeLevel;
  final String counterpartName;
  final DateTime createdAt;
  final int attemptCount;
  final int? latestScore;
  final int? latestTotal;
  final int? bestScore;

  factory PracticeAssignmentSummary.fromTeacherMap(Map<String, dynamic> map) =>
      _fromMap(map, counterpartKey: 'parent_name');

  factory PracticeAssignmentSummary.fromParentMap(Map<String, dynamic> map) =>
      _fromMap(map, counterpartKey: 'teacher_name');

  static PracticeAssignmentSummary _fromMap(
    Map<String, dynamic> map, {
    required String counterpartKey,
  }) {
    return PracticeAssignmentSummary(
      id: map['assignment_id'] as String,
      title: map['title'] as String,
      subject: map['subject'] as String,
      gradeLevel: _intValue(map['grade_level']),
      counterpartName: map[counterpartKey] as String? ?? 'Pengguna',
      createdAt: DateTime.parse(map['created_at'] as String).toLocal(),
      attemptCount: _intValue(map['attempt_count']),
      latestScore: _nullableInt(map['latest_score']),
      latestTotal: _nullableInt(map['latest_total']),
      bestScore: _nullableInt(map['best_score']),
    );
  }

  static int _intValue(Object? value) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    throw const FormatException('Nilai ringkasan latihan tidak valid.');
  }

  static int? _nullableInt(Object? value) {
    if (value == null) return null;
    return _intValue(value);
  }
}
