import 'package:flutter/foundation.dart';

import '../models/course_group_model.dart';
import '../models/course_model.dart';
import '../models/post_model.dart';
import '../repositories/explore_repository.dart';
import '../repositories/post_repository.dart';
import '../repositories/rating_repository.dart';
import '../utils/rating_utils.dart';

// Business logic for the Course profile: loads every offering of one course
// (one per teacher), the teachers' names and the ratings.
class CourseProfileController extends ChangeNotifier {
  final String courseName;
  final String userId; // the logged-in student (for their own ratings)

  CourseProfileController(this.courseName, {required this.userId});

  final ExploreRepository _repository = ExploreRepository.instance;

  CourseGroupModel? course;
  List<double> ratings = []; // every rating of every offering
  List<PostModel> posts = []; // posts tagged with this one, newest first

  // My stars for each teacher's section (courseId -> stars), if I rated it
  Map<String, int> myRatings = {};
  bool isLoading = true;
  String? errorMessage;

  Future<void> load() async {
    errorMessage = null;
    try {
      final courseData = await _repository.getCoursesByName(courseName);
      if (courseData.isEmpty) {
        errorMessage = 'This course could not be found.';
        return;
      }

      // Teacher names (each teacher is read once, all at the same time)
      final teacherIds = courseData
          .map((c) => c['teacherId'] as String? ?? '')
          .where((id) => id.isNotEmpty)
          .toSet()
          .toList();
      final teachers = await Future.wait(
        teacherIds.map(_repository.getTeacher),
      );
      final teacherNames = <String, String>{
        for (final teacher in teachers)
          if (teacher != null)
            teacher['id'] as String: teacher['name'] as String,
      };

      final ratingsByCourse = await _repository.getCourseRatings(
        courseData.map((c) => c['id'] as String).toList(),
      );

      final offerings =
          courseData
              .map(
                (c) => CourseModel.fromMap(
                  c,
                  teacherName:
                      teacherNames[c['teacherId']] ?? 'Unknown teacher',
                  ratings: ratingsByCourse[c['id']] ?? const [],
                ),
              )
              .toList()
            ..sort((a, b) => a.teacherName.compareTo(b.teacherName));

      ratings = ratingsByCourse.values.expand((list) => list).toList();
      posts = await PostRepository.instance.getPostsAboutCourse(courseName);
      await _loadMyRatings(offerings);
      course = CourseGroupModel(
        name: courseName,
        offerings: offerings,
        avgRating: averageRating(ratings),
        ratingCount: ratings.length,
      );
    } catch (e) {
      errorMessage = 'Could not load this course.';
      debugPrint('Course profile load failed: $e');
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

  // Every semester this course is offered in, e.g. [3, 5]
  List<int> get semesters {
    final all = <int>{};
    for (final offering in course?.offerings ?? const <CourseModel>[]) {
      all.addAll(offering.semesters);
    }
    return all.toList()..sort();
  }

  // How many ratings have 5, 4, 3, 2 and 1 stars (index 0 = 5 stars)
  List<int> get starCounts => countStars(ratings);

  // ---------------- MY RATINGS ----------------

  // One read per section (a course has only a few teachers)
  Future<void> _loadMyRatings(List<CourseModel> offerings) async {
    final stars = await Future.wait(
      offerings.map((o) => RatingRepository.instance.getMyRating(userId, o.id)),
    );
    myRatings = {
      for (int i = 0; i < offerings.length; i++)
        if (stars[i] != null) offerings[i].id: stars[i]!,
    };
  }

  bool isSavingRating = false;

  // courseId: the section (one teacher's course document) I am rating.
  // stars null removes my rating. Reloads the page afterwards.
  Future<void> saveMyRating(String courseId, int? stars) async {
    isSavingRating = true;
    notifyListeners();
    try {
      final repository = RatingRepository.instance;
      if (stars == null) {
        await repository.deleteMyRating(userId, courseId);
      } else {
        await repository.rateCourse(userId, courseId, stars);
      }
      await load();
    } finally {
      isSavingRating = false;
      notifyListeners();
    }
  }
}
