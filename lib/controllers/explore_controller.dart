import 'package:flutter/foundation.dart';

import '../models/course_group_model.dart';
import '../models/course_model.dart';
import '../models/teacher_model.dart';
import '../repositories/explore_repository.dart';

// Business logic for Explore: builds the teacher and course lists, works out
// average ratings, and handles the search box and the All/Teachers/Courses tabs.
class ExploreController extends ChangeNotifier {
  final ExploreRepository _repository = ExploreRepository.instance;

  // Tabs: 0 All, 1 Teachers, 2 Courses
  static const List<String> tabs = ['All', 'Teachers', 'Courses'];
  static const int topCount = 5; // cards per section on the "All" tab

  List<TeacherModel> teachers = []; // A to Z
  List<CourseGroupModel> courses = []; // one per course name, A to Z
  bool isLoading = true;
  String? errorMessage;
  int tabIndex = 0;
  String query = '';

  Future<void> load() async {
    errorMessage = null;
    try {
      final teacherData = await _repository.getTeachers();
      final courseData = await _repository.getCourses();
      final ratingData = await _repository.getRatings();

      final teacherRatings = _groupRatings(ratingData, 'teacherId');
      final courseRatings = _groupRatings(ratingData, 'courseId');

      // teacher id -> teacher name
      final teacherNames = {
        for (final t in teacherData) t['id'] as String: t['name'] as String,
      };

      final offerings = courseData
          .map((c) => _buildCourse(c, teacherNames, courseRatings))
          .toList();

      teachers =
          teacherData
              .map((t) => _buildTeacher(t, offerings, teacherRatings))
              .toList()
            ..sort((a, b) => a.name.compareTo(b.name));
      courses = _groupCourses(offerings, courseRatings);
    } catch (e) {
      errorMessage = 'Could not load teachers and courses.';
      debugPrint('Explore load failed: $e');
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  // "Try again" after an error: shows the spinner while loading
  Future<void> retry() async {
    isLoading = true;
    notifyListeners();
    await load();
  }

  // ---------------- SEARCH & TABS ----------------

  void selectTab(int index) {
    tabIndex = index;
    notifyListeners();
  }

  void search(String text) {
    query = text;
    notifyListeners();
  }

  bool get isSearching => query.trim().isNotEmpty;

  bool _matches(String text) =>
      text.toLowerCase().contains(query.trim().toLowerCase());

  // A teacher matches by their name or the name of a course they teach
  List<TeacherModel> get filteredTeachers {
    if (!isSearching) return teachers;
    return teachers
        .where((t) => _matches(t.name) || t.courseNames.any(_matches))
        .toList();
  }

  // A course matches by its name or the name of one of its teachers
  List<CourseGroupModel> get filteredCourses {
    if (!isSearching) return courses;
    return courses
        .where((c) => _matches(c.name) || c.teacherNames.any(_matches))
        .toList();
  }

  // Best rated first (only ones that have ratings), for the "All" tab
  List<TeacherModel> get topTeachers {
    final rated = teachers.where((t) => t.ratingCount > 0).toList()
      ..sort((a, b) => b.avgRating.compareTo(a.avgRating));
    return rated.take(topCount).toList();
  }

  List<CourseGroupModel> get topCourses {
    final rated = courses.where((c) => c.ratingCount > 0).toList()
      ..sort((a, b) => b.avgRating.compareTo(a.avgRating));
    return rated.take(topCount).toList();
  }

  // ---------------- BUILDING THE LISTS ----------------

  // Groups ratings by teacherId or courseId, e.g. {'teacher_1': [5.0, 4.5]}
  Map<String, List<double>> _groupRatings(
    List<Map<String, dynamic>> ratings,
    String field,
  ) {
    final map = <String, List<double>>{};
    for (final rating in ratings) {
      final id = rating[field];
      if (id == null) continue;
      map
          .putIfAbsent(id as String, () => [])
          .add((rating['rating'] as num).toDouble());
    }
    return map;
  }

  double _average(List<double> list) {
    if (list.isEmpty) return 0;
    return list.reduce((a, b) => a + b) / list.length;
  }

  CourseModel _buildCourse(
    Map<String, dynamic> data,
    Map<String, String> teacherNames,
    Map<String, List<double>> courseRatings,
  ) {
    final id = data['id'] as String;
    final teacherId = data['teacherId'] as String? ?? '';
    final ratings = courseRatings[id] ?? [];

    return CourseModel(
      id: id,
      name: data['name'] as String,
      teacherId: teacherId,
      teacherName: teacherNames[teacherId] ?? '',
      avgRating: _average(ratings),
      ratingCount: ratings.length,
      type: data['type'] as String?,
      programs: List<String>.from(data['programs'] ?? const []),
      semesters: List<int>.from(data['semesters'] ?? const []),
      estimatedCreditHours: data['estimatedCreditHours'] as int?,
    );
  }

  TeacherModel _buildTeacher(
    Map<String, dynamic> data,
    List<CourseModel> offerings,
    Map<String, List<double>> teacherRatings,
  ) {
    final id = data['id'] as String;
    final ratings = teacherRatings[id] ?? [];

    return TeacherModel(
      id: id,
      name: data['name'] as String,
      avgRating: _average(ratings),
      ratingCount: ratings.length,
      courseNames: offerings
          .where((c) => c.teacherId == id)
          .map((c) => c.name)
          .toList(),
    );
  }

  // Puts offerings with the same course name together, A to Z
  List<CourseGroupModel> _groupCourses(
    List<CourseModel> offerings,
    Map<String, List<double>> courseRatings,
  ) {
    final byName = <String, List<CourseModel>>{};
    for (final offering in offerings) {
      byName.putIfAbsent(offering.name, () => []).add(offering);
    }

    final groups = byName.entries.map((entry) {
      // every rating of every teacher's offering of this course
      final ratings = [
        for (final offering in entry.value) ...?courseRatings[offering.id],
      ];
      return CourseGroupModel(
        name: entry.key,
        offerings: entry.value
          ..sort((a, b) => a.teacherName.compareTo(b.teacherName)),
        avgRating: _average(ratings),
        ratingCount: ratings.length,
      );
    }).toList();

    return groups..sort((a, b) => a.name.compareTo(b.name));
  }
}
