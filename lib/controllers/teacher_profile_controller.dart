import 'package:flutter/foundation.dart';

import '../models/course_model.dart';
import '../models/teacher_model.dart';
import '../repositories/explore_repository.dart';

// Business logic for the Teacher profile: loads one teacher, their courses
// and their ratings, and works out the 5★ ... 1★ breakdown.
class TeacherProfileController extends ChangeNotifier {
  final String teacherId;

  TeacherProfileController(this.teacherId);

  final ExploreRepository _repository = ExploreRepository.instance;

  TeacherModel? teacher;
  List<CourseModel> courses = [];
  List<double> ratings = [];
  bool isLoading = true;
  String? errorMessage;

  Future<void> load() async {
    errorMessage = null;
    try {
      final data = await _repository.getTeacher(teacherId);
      if (data == null) {
        errorMessage = 'This teacher could not be found.';
        return;
      }
      final name = data['name'] as String;
      final courseData = await _repository.getCoursesOfTeacher(teacherId);
      ratings = await _repository.getTeacherRatings(teacherId);

      courses =
          courseData
              .map((c) => CourseModel.fromMap(c, teacherName: name))
              .toList()
            ..sort((a, b) => a.name.compareTo(b.name));

      teacher = TeacherModel(
        id: teacherId,
        name: name,
        avgRating: ratings.isEmpty
            ? 0
            : ratings.reduce((a, b) => a + b) / ratings.length,
        ratingCount: ratings.length,
        courseNames: courses.map((c) => c.name).toList(),
      );
    } catch (e) {
      errorMessage = 'Could not load this teacher.';
      debugPrint('Teacher profile load failed: $e');
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  Future<void> retry() async {
    isLoading = true;
    notifyListeners();
    await load();
  }

  // Programs this teacher teaches, e.g. ['BCS', 'BSE']
  List<String> get programs {
    final all = <String>{};
    for (final course in courses) {
      all.addAll(course.programs);
    }
    return all.toList()..sort();
  }

  // How many ratings have 5, 4, 3, 2 and 1 stars (index 0 = 5 stars).
  // Half ratings are rounded: 4.5 counts as 5 stars, 3.5 as 4 stars.
  List<int> get starCounts {
    final counts = [0, 0, 0, 0, 0];
    for (final rating in ratings) {
      final stars = rating.round().clamp(1, 5);
      counts[5 - stars]++;
    }
    return counts;
  }
}
