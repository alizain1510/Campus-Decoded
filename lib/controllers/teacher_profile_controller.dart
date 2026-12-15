import 'package:flutter/foundation.dart';

import '../models/course_model.dart';
import '../models/post_model.dart';
import '../models/rating_details_model.dart';
import '../models/review_model.dart';
import '../models/teacher_model.dart';
import '../models/user_model.dart';
import '../repositories/explore_repository.dart';
import '../repositories/post_repository.dart';
import '../repositories/rating_repository.dart';
import '../utils/rating_utils.dart';

// Business logic for the Teacher profile: loads one teacher, their courses,
// ratings, written reviews and tagged posts, works out the 5★ ... 1★
// breakdown, and saves my own rating / review.
class TeacherProfileController extends ChangeNotifier {
  final String teacherId;
  final UserModel user; // the logged-in student (for their own review)

  TeacherProfileController(this.teacherId, {required this.user});

  final ExploreRepository _repository = ExploreRepository.instance;

  TeacherModel? teacher;
  List<CourseModel> courses = [];
  List<ReviewModel> allRatings = []; // every rating, with or without text
  List<PostModel> posts = []; // posts tagged with this one, newest first
  ReviewModel? myReview; // my rating (and text), null if not rated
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
      allRatings = await RatingRepository.instance.getTeacherRatings(teacherId);
      posts = await PostRepository.instance.getPostsAboutTeacher(teacherId);
      // my own rating is one of them: its id is "<my uid>_<teacherId>"
      myReview = allRatings
          .where((r) => r.id == '${user.id}_$teacherId')
          .firstOrNull;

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

  // The star values, e.g. [5.0, 4.0, 4.5]
  List<double> get ratings => allRatings.map((r) => r.rating).toList();

  // The ratings with text or answers (not stars only), newest first
  List<ReviewModel> get reviews => ReviewModel.writtenReviews(allRatings);

  // Every student's extra answers (strictness, workload, marks, ...)
  List<RatingDetails> get details => allRatings.map((r) => r.details).toList();

  int? get myStars => myReview?.stars;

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

  // ---------------- POSTS / REVIEWS TABS ----------------

  int tabIndex = 0; // 0 = Posts, 1 = Reviews

  void selectTab(int index) {
    tabIndex = index;
    notifyListeners();
  }

  // ---------------- MY RATING & REVIEW ----------------

  bool isSavingRating = false;

  // stars null removes my rating (and review). Reloads the page so the
  // average, the breakdown and the reviews are up to date.
  Future<void> saveMyRating(
    int? stars,
    String review,
    RatingDetails details,
  ) async {
    isSavingRating = true;
    notifyListeners();
    try {
      final repository = RatingRepository.instance;
      if (stars == null) {
        await repository.deleteMyRating(user.id, teacherId);
      } else {
        await repository.rateTeacher(user, teacherId, stars, review, details);
      }
      await load();
    } finally {
      isSavingRating = false;
      notifyListeners();
    }
  }
}
