import 'package:cloud_firestore/cloud_firestore.dart';

// Reads the "teachers", "courses" and "ratings" collections from Firestore.
// It returns plain data; ExploreController turns it into models and
// works out the average ratings.
class ExploreRepository {
  static final ExploreRepository instance = ExploreRepository._();
  ExploreRepository._();

  final FirebaseFirestore _db = FirebaseFirestore.instance;

  // Each item is the document's fields plus its 'id'
  Future<List<Map<String, dynamic>>> _readAll(String collection) async {
    final snapshot = await _db.collection(collection).get();
    return snapshot.docs.map((doc) => {...doc.data(), 'id': doc.id}).toList();
  }

  // {id, name, order}
  Future<List<Map<String, dynamic>>> getTeachers() => _readAll('teachers');

  // {id, name, teacherId, order}
  Future<List<Map<String, dynamic>>> getCourses() => _readAll('courses');

  // {id, userId, rating, and teacherId OR courseId}
  Future<List<Map<String, dynamic>>> getRatings() => _readAll('ratings');

  // ---------------- ONE TEACHER (Teacher profile) ----------------

  // The teacher's fields plus 'id', or null if the teacher does not exist
  Future<Map<String, dynamic>?> getTeacher(String teacherId) async {
    final doc = await _db.collection('teachers').doc(teacherId).get();
    if (!doc.exists) return null;
    return {...doc.data()!, 'id': doc.id};
  }

  // Every course this teacher teaches
  Future<List<Map<String, dynamic>>> getCoursesOfTeacher(
    String teacherId,
  ) async {
    final snapshot = await _db
        .collection('courses')
        .where('teacherId', isEqualTo: teacherId)
        .get();
    return snapshot.docs.map((doc) => {...doc.data(), 'id': doc.id}).toList();
  }

  // The rating values (e.g. 4.5) given to this teacher
  Future<List<double>> getTeacherRatings(String teacherId) async {
    final snapshot = await _db
        .collection('ratings')
        .where('teacherId', isEqualTo: teacherId)
        .get();
    return snapshot.docs
        .map((doc) => (doc.data()['rating'] as num).toDouble())
        .toList();
  }

  // ---------------- ONE COURSE (Course profile) ----------------

  // Every offering of a course (one document per teacher), found by name
  Future<List<Map<String, dynamic>>> getCoursesByName(String name) async {
    final snapshot = await _db
        .collection('courses')
        .where('name', isEqualTo: name)
        .get();
    return snapshot.docs.map((doc) => {...doc.data(), 'id': doc.id}).toList();
  }

  // The rating values of these course documents, grouped by course id.
  // Firestore's whereIn allows at most 30 ids, so we ask in groups of 30.
  Future<Map<String, List<double>>> getCourseRatings(
    List<String> courseIds,
  ) async {
    final result = <String, List<double>>{};
    for (int start = 0; start < courseIds.length; start += 30) {
      final end = start + 30 < courseIds.length ? start + 30 : courseIds.length;
      final snapshot = await _db
          .collection('ratings')
          .where('courseId', whereIn: courseIds.sublist(start, end))
          .get();
      for (final doc in snapshot.docs) {
        final data = doc.data();
        result
            .putIfAbsent(data['courseId'] as String, () => [])
            .add((data['rating'] as num).toDouble());
      }
    }
    return result;
  }
}
