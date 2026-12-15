import 'package:cloud_firestore/cloud_firestore.dart';

import 'rating_details_model.dart';

// One student's rating of a teacher or a course section, with an optional
// written review and optional answers like strictness or workload
// (a document in the "ratings" collection).
// Only the uid and the anonymous ID are stored, never the name or email.
class ReviewModel {
  final String
  id; // "<uid>_<teacherId or courseId>" (old sample ratings differ)
  final String userId;
  final String? anonymousId; // missing on the old sample ratings
  final double rating; // 1 to 5 stars
  final String review; // '' when the student only gave stars
  final DateTime? updatedAt;
  final String? teacherId; // set when a teacher was rated
  final String? courseId; // set when a course section was rated
  final RatingDetails details; // strictness, workload, marks, ...

  ReviewModel({
    required this.id,
    required this.userId,
    required this.rating,
    this.anonymousId,
    this.review = '',
    this.updatedAt,
    this.teacherId,
    this.courseId,
    this.details = const RatingDetails(),
  });

  bool get hasText => review.trim().isNotEmpty;

  // Shown in the Reviews tab: has text or at least one answered question
  bool get hasContent => hasText || !details.isEmpty;

  // Teacher ratings have a teacherId, course ratings a courseId
  RatingKind get kind =>
      teacherId != null ? RatingKind.teacher : RatingKind.course;

  int get stars => rating.round().clamp(1, 5);

  factory ReviewModel.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data()!;
    final time = data['updatedAt'];
    return ReviewModel(
      id: doc.id,
      userId: data['userId'] as String? ?? '',
      anonymousId: data['anonymousId'] as String?,
      rating: (data['rating'] as num).toDouble(),
      review: data['review'] as String? ?? '',
      // the server time can be missing for a moment right after saving
      updatedAt: time is Timestamp ? time.toDate() : null,
      teacherId: data['teacherId'] as String?,
      courseId: data['courseId'] as String?,
      details: RatingDetails.fromMap(data),
    );
  }

  // The ratings with text or answers (not stars only), newest first
  static List<ReviewModel> writtenReviews(List<ReviewModel> all) {
    final written = all.where((r) => r.hasContent).toList();
    written.sort((a, b) {
      final aTime = a.updatedAt ?? DateTime.now();
      final bTime = b.updatedAt ?? DateTime.now();
      return bTime.compareTo(aTime);
    });
    return written;
  }
}
