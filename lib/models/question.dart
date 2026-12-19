class Question {
  Question({
    required this.id,
    required this.subject,
    required this.gradeLevel,
    required this.prompt,
    required List<String> options,
    required this.correctOptionIndex,
    this.explanation,
    this.teacherId,
    this.isPublished = false,
  }) : options = List<String>.unmodifiable(options) {
    if (id.trim().isEmpty) {
      throw ArgumentError.value(id, 'id', 'Tidak boleh kosong.');
    }
    if (subject.trim().isEmpty) {
      throw ArgumentError.value(subject, 'subject', 'Tidak boleh kosong.');
    }
    if (gradeLevel < 1 || gradeLevel > 6) {
      throw RangeError.range(gradeLevel, 1, 6, 'gradeLevel');
    }
    if (prompt.trim().isEmpty) {
      throw ArgumentError.value(prompt, 'prompt', 'Tidak boleh kosong.');
    }
    if (this.options.length < 2 ||
        this.options.any((option) => option.trim().isEmpty)) {
      throw ArgumentError.value(
        options,
        'options',
        'Pilihan soal tidak valid.',
      );
    }
    if (correctOptionIndex < 0 || correctOptionIndex >= this.options.length) {
      throw RangeError.range(
        correctOptionIndex,
        0,
        this.options.length - 1,
        'correctOptionIndex',
      );
    }
  }

  final String id;
  final String subject;
  final int gradeLevel;
  final String prompt;
  final List<String> options;
  final int correctOptionIndex;
  final String? explanation;
  final String? teacherId;
  final bool isPublished;

  factory Question.fromMap(Map<String, dynamic> map) {
    final rawOptions = map['options'];
    if (rawOptions is! List || rawOptions.any((option) => option is! String)) {
      throw const FormatException('Pilihan jawaban soal tidak valid.');
    }

    return Question(
      id: _requiredId(map, 'id'),
      subject: _requiredString(map, 'subject'),
      gradeLevel: _requiredInt(map, 'grade_level'),
      prompt: _requiredString(map, 'prompt'),
      options: rawOptions.map((option) => option as String).toList(),
      correctOptionIndex: _requiredInt(map, 'correct_option_index'),
      explanation: _optionalString(map['explanation']),
      teacherId: map['teacher_id'] as String?,
      isPublished: map['is_published'] == true,
    );
  }

  static String _requiredString(Map<String, dynamic> map, String key) {
    final value = map[key];
    if (value is String && value.trim().isNotEmpty) return value;
    throw FormatException('Kolom soal "$key" kosong atau tidak valid.');
  }

  static String? _optionalString(Object? value) {
    if (value == null) return null;
    if (value is String) return value;
    throw const FormatException('Penjelasan soal tidak valid.');
  }

  static int _requiredInt(Map<String, dynamic> map, String key) {
    final value = map[key];
    if (value is int) return value;
    if (value is num && value == value.toInt()) return value.toInt();
    throw FormatException('Kolom soal "$key" bukan bilangan bulat.');
  }

  static String _requiredId(Map<String, dynamic> map, String key) {
    final value = map[key];
    if (value is String && value.trim().isNotEmpty) return value;
    if (value is int && value > 0) return value.toString();
    if (value is num && value == value.toInt() && value > 0) {
      return value.toInt().toString();
    }
    throw FormatException('Kolom soal "$key" tidak valid.');
  }
}
