import 'package:flutter/foundation.dart';

import '../models/post_tag_model.dart';
import '../models/teacher_model.dart';
import '../models/user_model.dart';
import '../repositories/explore_repository.dart';
import '../repositories/post_repository.dart';
import '../utils/app_exception.dart';
import '../utils/validators.dart';

// Business logic for Create Post: the optional teacher / course tag and
// publishing the post.
class CreatePostController extends ChangeNotifier {
  // initialTag: set by the "Ask a Question" buttons on the profiles
  CreatePostController({PostTagModel initialTag = const PostTagModel()})
    : tag = initialTag;

  bool isLoading = false; // publishing

  // ---------------- TAG ----------------

  PostTagModel tag;

  // Everything the user can pick from (read once, when a picker first opens)
  List<TeacherModel> _teachers = []; // with the names of their courses
  bool _optionsLoaded = false;

  bool isLoadingOptions = false;

  // Reads every teacher and course. Throws if Firestore cannot be reached.
  Future<void> loadTagOptions() async {
    if (_optionsLoaded) return;
    isLoadingOptions = true;
    notifyListeners();
    try {
      await _readTagOptions();
    } finally {
      isLoadingOptions = false;
      notifyListeners();
    }
  }

  Future<void> _readTagOptions() async {
    final repository = ExploreRepository.instance;
    final teacherData = await repository.getTeachers();
    final courseData = await repository.getCourses();

    final coursesOfTeacher = <String, Set<String>>{};
    for (final course in courseData) {
      coursesOfTeacher
          .putIfAbsent(course['teacherId'] as String? ?? '', () => {})
          .add(course['name'] as String);
    }
    _teachers =
        teacherData
            .map(
              (t) => TeacherModel(
                id: t['id'] as String,
                name: t['name'] as String,
                avgRating: 0,
                ratingCount: 0,
                courseNames: (coursesOfTeacher[t['id']] ?? {}).toList()..sort(),
              ),
            )
            .toList()
          ..sort((a, b) => a.name.compareTo(b.name));
    _optionsLoaded = true;
  }

  // Teachers to pick from. When a course is already picked, only the
  // teachers of that course, so the two tags always match.
  List<TeacherModel> get teacherOptions {
    final course = tag.courseName;
    if (course == null) return _teachers;
    return _teachers.where((t) => t.courseNames.contains(course)).toList();
  }

  // Course names to pick from. When a teacher is already picked, only
  // the courses that teacher teaches.
  List<String> get courseOptions {
    final names = <String>{};
    for (final teacher in _teachers) {
      if (tag.hasTeacher && teacher.id != tag.teacherId) continue;
      names.addAll(teacher.courseNames);
    }
    return names.toList()..sort();
  }

  void selectTeacher(TeacherModel teacher) {
    tag = PostTagModel(
      teacherId: teacher.id,
      teacherName: teacher.name,
      courseName: tag.courseName,
    );
    notifyListeners();
  }

  void removeTeacher() {
    tag = PostTagModel(courseName: tag.courseName);
    notifyListeners();
  }

  void selectCourse(String courseName) {
    tag = PostTagModel(
      teacherId: tag.teacherId,
      teacherName: tag.teacherName,
      courseName: courseName,
    );
    notifyListeners();
  }

  void removeCourse() {
    tag = PostTagModel(teacherId: tag.teacherId, teacherName: tag.teacherName);
    notifyListeners();
  }

  // ---------------- PUBLISH ----------------

  // Saves a new post under the user's anonymous ID (with the tag, if any)
  Future<void> publish(UserModel user, String content) async {
    final error = Validators.postContent(content);
    if (error != null) throw AppException(error);

    isLoading = true;
    notifyListeners();
    try {
      await PostRepository.instance.createPost(user, content.trim(), tag: tag);
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }
}
