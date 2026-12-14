import 'package:cloud_firestore/cloud_firestore.dart';

// Saves a student's own star rating (1 to 5) of a teacher or a course.
// The document id is "<uid>_<teacherId or courseId>", so each student has
// at most one rating per teacher / course and can change or remove it.
// Only the uid is stored, never the name or email.
class RatingRepository {
  static final RatingRepository instance = RatingRepository._();
  RatingRepository._();

  final FirebaseFirestore _db = FirebaseFirestore.instance;

  DocumentReference<Map<String, dynamic>> _myRating(
    String uid,
    String targetId,
  ) {
    return _db.collection('ratings').doc('${uid}_$targetId');
  }

  // My stars for this teacher / course, or null if I have not rated it
  Future<int?> getMyRating(String uid, String targetId) async {
    final doc = await _myRating(uid, targetId).get();
    if (!doc.exists) return null;
    return (doc.data()!['rating'] as num).round();
  }

  // Creates my rating, or changes it if I rated before
  Future<void> rateTeacher(String uid, String teacherId, int stars) async {
    await _myRating(
      uid,
      teacherId,
    ).set({'userId': uid, 'teacherId': teacherId, 'rating': stars});
  }

  // courseId: the course document of one teacher (one section)
  Future<void> rateCourse(String uid, String courseId, int stars) async {
    await _myRating(
      uid,
      courseId,
    ).set({'userId': uid, 'courseId': courseId, 'rating': stars});
  }

  Future<void> deleteMyRating(String uid, String targetId) async {
    await _myRating(uid, targetId).delete();
  }
}
