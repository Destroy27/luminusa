class TeacherRatingSummary {
  const TeacherRatingSummary({this.averageRating = 0, this.reviewCount = 0});

  final double averageRating;
  final int reviewCount;

  factory TeacherRatingSummary.fromMap(Map<String, dynamic> map) {
    final averageRating = map['average_rating'];
    final reviewCount = map['review_count'];
    return TeacherRatingSummary(
      averageRating: averageRating is num ? averageRating.toDouble() : 0,
      reviewCount: reviewCount is num ? reviewCount.toInt() : 0,
    );
  }
}

class TeacherReview {
  const TeacherReview({
    required this.rating,
    required this.createdAt,
    this.comment,
  });

  final int rating;
  final DateTime? createdAt;
  final String? comment;

  factory TeacherReview.fromMap(Map<String, dynamic> map) {
    final rating = map['rating'];
    final createdAt = map['created_at']?.toString();
    final comment = map['comment']?.toString().trim();
    return TeacherReview(
      rating: rating is num ? rating.toInt() : 0,
      createdAt: createdAt == null ? null : DateTime.tryParse(createdAt),
      comment: comment == null || comment.isEmpty ? null : comment,
    );
  }
}

class ReviewableBooking {
  const ReviewableBooking({
    required this.id,
    required this.subject,
    required this.scheduledAt,
  });

  final String id;
  final String subject;
  final DateTime scheduledAt;

  factory ReviewableBooking.fromMap(Map<String, dynamic> map) {
    return ReviewableBooking(
      id: map['id'].toString(),
      subject: map['subject'].toString(),
      scheduledAt: DateTime.parse(map['scheduled_at'].toString()),
    );
  }
}
