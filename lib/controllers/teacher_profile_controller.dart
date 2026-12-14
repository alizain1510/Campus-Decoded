import 'package:flutter/foundation.dart';

import '../models/course_model.dart';
import '../models/post_model.dart';
import '../models/teacher_model.dart';
import '../repositories/explore_repository.dart';
import '../repositories/post_repository.dart';
import '../repositories/rating_repository.dart';
import '../utils/rating_utils.dart';

// Business logic for the Teacher profile: loads one teacher, their courses
// and their ratings, and works out the 5★ ... 1★ breakdown.
class TeacherProfileController extends ChangeNotifier {
  final String teacherId;
  final String userId; // the logged-in student (for their own rating)

  TeacherProfileController(this.teacherId, {required this.userId});

  final ExploreRepository _repository = ExploreRepository.instance;

  TeacherModel? teacher;
  List<CourseModel> courses = [];
  List<double> ratings = [];
  List<PostModel> posts = []; // posts tagged with this one, newest first
  int? myRating; // my stars for this teacher, null if not rated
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
      posts = await PostRepository.instance.getPostsAboutTeacher(teacherId);
      myRating = await RatingRepository.instance.getMyRating(userId, teacherId);

      courses =
          courseData
              .map((c) => CourseModel.fromMap(c, teacherName: name))
              .toList()
            ..sort((a, b) => a.name.compareTo(b.name));

      teacher = TeacherModel(
        id: teacherId,
        name: name,
        avgRating: averageRating(ratings),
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

  // How many ratings have 5, 4, 3, 2 and 1 stars (index 0 = 5 stars)
  List<int> get starCounts => countStars(ratings);

  // ---------------- MY RATING ----------------

  bool isSavingRating = false;

  // stars null removes my rating. Reloads the page so the average,
  // the breakdown and my rating are up to date.
  Future<void> saveMyRating(int? stars) async {
    isSavingRating = true;
    notifyListeners();
    try {
      final repository = RatingRepository.instance;
      if (stars == null) {
        await repository.deleteMyRating(userId, teacherId);
      } else {
        await repository.rateTeacher(userId, teacherId, stars);
      }
      await load();
    } finally {
      isSavingRating = false;
      notifyListeners();
    }
  }
}
