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
}
