import 'package:flutter/foundation.dart';

import '../models/course_group_model.dart';
import '../models/course_model.dart';
import '../models/post_model.dart';
import '../models/rating_details_model.dart';
import '../models/review_model.dart';
import '../models/user_model.dart';
import '../repositories/explore_repository.dart';
import '../repositories/post_repository.dart';
import '../repositories/rating_repository.dart';
import '../utils/rating_utils.dart';

// Business logic for the Course profile: loads every offering of one course
// (one per teacher), the teachers' names, the ratings and written reviews,
// and the tagged posts; saves my own rating / review of a section.
class CourseProfileController extends ChangeNotifier {
  final String courseName;
  final UserModel user; // the logged-in student (for their own reviews)

  CourseProfileController(this.courseName, {required this.user});

  final ExploreRepository _repository = ExploreRepository.instance;

  CourseGroupModel? course;
  List<ReviewModel> allRatings = []; // every rating of every offering
  List<PostModel> posts = []; // posts tagged with this one, newest first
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

      allRatings = await RatingRepository.instance.getCourseRatings(
        courseData.map((c) => c['id'] as String).toList(),
      );

      final offerings =
          courseData
              .map(
                (c) => CourseModel.fromMap(
                  c,
                  teacherName:
                      teacherNames[c['teacherId']] ?? 'Unknown teacher',
                  ratings: _ratingsOf(c['id'] as String),
                ),
              )
              .toList()
            ..sort((a, b) => a.teacherName.compareTo(b.teacherName));

      posts = await PostRepository.instance.getPostsAboutCourse(courseName);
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

  // The star values of one section (one teacher's course document)
  List<double> _ratingsOf(String courseId) {
    return allRatings
        .where((r) => r.courseId == courseId)
        .map((r) => r.rating)
        .toList();
  }

  // Every star value of every section
  List<double> get ratings => allRatings.map((r) => r.rating).toList();

  // The ratings with text or answers (not stars only), newest first
  List<ReviewModel> get reviews => ReviewModel.writtenReviews(allRatings);

  // Every student's extra answers (strictness, workload, marks, ...)
  List<RatingDetails> get details => allRatings.map((r) => r.details).toList();

  // The teacher a review is about, e.g. "Dr. Ali Khan" (shown on the card)
  String teacherNameOf(ReviewModel review) {
    for (final offering in course?.offerings ?? const <CourseModel>[]) {
      if (offering.id == review.courseId) return offering.teacherName;
    }
    return '';
  }

  // My rating of one section, null if I have not rated it.
  // Its id is "<my uid>_<courseId>".
  ReviewModel? myReviewOf(String courseId) {
    return allRatings.where((r) => r.id == '${user.id}_$courseId').firstOrNull;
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

  // ---------------- POSTS / REVIEWS TABS ----------------

  int tabIndex = 0; // 0 = Posts, 1 = Reviews

  void selectTab(int index) {
    tabIndex = index;
    notifyListeners();
  }

  // ---------------- MY RATING & REVIEW ----------------

  bool isSavingRating = false;

  // courseId: the section (one teacher's course document) I am rating.
  // stars null removes my rating (and review). Reloads the page afterwards.
  Future<void> saveMyRating(
    String courseId,
    int? stars,
    String review,
    RatingDetails details,
  ) async {
    isSavingRating = true;
    notifyListeners();
    try {
      final repository = RatingRepository.instance;
      if (stars == null) {
        await repository.deleteMyRating(user.id, courseId);
      } else {
        await repository.rateCourse(user, courseId, stars, review, details);
      }
      await load();
    } finally {
      isSavingRating = false;
      notifyListeners();
    }
  }
}
