import 'package:flutter/foundation.dart';
import '../models/course_model.dart';
import '../models/teacher_model.dart';
import '../repositories/explore_repository.dart';

// Business logic for Explore: builds the teacher and course lists and
// works out each one's average rating from the stored ratings.
class ExploreController extends ChangeNotifier {
  final ExploreRepository _repository = ExploreRepository.instance;

  List<TeacherModel> teachers = [];
  List<CourseModel> courses = [];
  bool isLoading = true;

  Future<void> load() async {
    try {
      final teacherData = await _repository.getTeachers();
      final courseData = await _repository.getCourses();
      final ratingData = await _repository.getRatings();

      // Keep the same order as in the seed data
      teacherData.sort(_byOrder);
      courseData.sort(_byOrder);

      teachers = _buildTeachers(teacherData, courseData, ratingData);
      courses = _buildCourses(teacherData, courseData, ratingData);
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  int _byOrder(Map<String, dynamic> a, Map<String, dynamic> b) =>
      (a['order'] as int).compareTo(b['order'] as int);

  // Groups ratings by teacherId or courseId, e.g. {'teacher_1': [5.0, 4.5]}
  Map<String, List<double>> _groupRatings(
      List<Map<String, dynamic>> ratings, String field) {
    final map = <String, List<double>>{};
    for (final rating in ratings) {
      final id = rating[field];
      if (id == null) continue;
      map.putIfAbsent(id as String, () => []).add(
            (rating['rating'] as num).toDouble(),
          );
    }
    return map;
  }

  double _average(List<double>? list) {
    if (list == null || list.isEmpty) return 0;
    return list.reduce((a, b) => a + b) / list.length;
  }

  List<TeacherModel> _buildTeachers(
    List<Map<String, dynamic>> teacherData,
    List<Map<String, dynamic>> courseData,
    List<Map<String, dynamic>> ratingData,
  ) {
    final ratings = _groupRatings(ratingData, 'teacherId');

    return teacherData.map((teacher) {
      final id = teacher['id'] as String;
      final myCourses = courseData
          .where((c) => c['teacherId'] == id)
          .map((c) => c['name'] as String)
          .toList();
      final myRatings = ratings[id];

      return TeacherModel(
        id: id,
        name: teacher['name'] as String,
        avgRating: _average(myRatings),
        ratingCount: myRatings?.length ?? 0,
        courseCount: myCourses.length,
        courseNames: myCourses.join(', '),
      );
    }).toList();
  }

  List<CourseModel> _buildCourses(
    List<Map<String, dynamic>> teacherData,
    List<Map<String, dynamic>> courseData,
    List<Map<String, dynamic>> ratingData,
  ) {
    final ratings = _groupRatings(ratingData, 'courseId');

    // teacher id -> teacher name
    final teacherNames = {
      for (final t in teacherData) t['id'] as String: t['name'] as String,
    };

    return courseData.map((course) {
      final id = course['id'] as String;
      final myRatings = ratings[id];

      return CourseModel(
        id: id,
        name: course['name'] as String,
        teacherName: teacherNames[course['teacherId']] ?? '',
        avgRating: _average(myRatings),
        ratingCount: myRatings?.length ?? 0,
      );
    }).toList();
  }
}
