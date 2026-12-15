import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/rating_details_model.dart';
import '../models/review_model.dart';
import '../models/user_model.dart';

// A student's own star rating (1 to 5) of a teacher or a course section,
// with an optional written review and optional answers (strictness,
// workload, marks, ...).
// The document id is "<uid>_<teacherId or courseId>", so each student has
// at most one rating per teacher / course and can change or remove it.
// Only the uid and the anonymous ID are stored, never the name or email.
class RatingRepository {
  static final RatingRepository instance = RatingRepository._();
  RatingRepository._();

  final FirebaseFirestore _db = FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> get _ratings =>
      _db.collection('ratings');

  DocumentReference<Map<String, dynamic>> _myRating(
    String uid,
    String targetId,
  ) {
    return _ratings.doc('${uid}_$targetId');
  }

  // ---------------- READ ----------------

  // Every rating of a teacher (with or without written text)
  Future<List<ReviewModel>> getTeacherRatings(String teacherId) async {
    final snapshot = await _ratings
        .where('teacherId', isEqualTo: teacherId)
        .get();
    return snapshot.docs.map((doc) => ReviewModel.fromDoc(doc)).toList();
  }

  // Every rating of these course documents (one per teacher's section).
  // Firestore's whereIn allows at most 30 ids, so we ask in groups of 30.
  Future<List<ReviewModel>> getCourseRatings(List<String> courseIds) async {
    final result = <ReviewModel>[];
    for (int start = 0; start < courseIds.length; start += 30) {
      final end = start + 30 < courseIds.length ? start + 30 : courseIds.length;
      final snapshot = await _ratings
          .where('courseId', whereIn: courseIds.sublist(start, end))
          .get();
      result.addAll(snapshot.docs.map((doc) => ReviewModel.fromDoc(doc)));
    }
    return result;
  }

  // ---------------- WRITE ----------------

  // Creates my rating, or replaces it if I rated before.
  // review: '' to give stars only; details: only the answered questions.
  Future<void> rateTeacher(
    UserModel user,
    String teacherId,
    int stars,
    String review,
    RatingDetails details,
  ) async {
    await _myRating(
      user.id,
      teacherId,
    ).set(_fields(user, stars, review, details)..['teacherId'] = teacherId);
  }

  // courseId: the course document of one teacher (one section)
  Future<void> rateCourse(
    UserModel user,
    String courseId,
    int stars,
    String review,
    RatingDetails details,
  ) async {
    await _myRating(
      user.id,
      courseId,
    ).set(_fields(user, stars, review, details)..['courseId'] = courseId);
  }

  Map<String, dynamic> _fields(
    UserModel user,
    int stars,
    String review,
    RatingDetails details,
  ) {
    return {
      ...details.toMap(),
      'userId': user.id,
      'anonymousId': user.anonymousId, // shown on the review, never the name
      'rating': stars,
      if (review.trim().isNotEmpty) 'review': review.trim(),
      'updatedAt': FieldValue.serverTimestamp(), // the rules check this
    };
  }

  Future<void> deleteMyRating(String uid, String targetId) async {
    await _myRating(uid, targetId).delete();
  }
}
