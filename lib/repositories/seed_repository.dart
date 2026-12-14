import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

// Uploads the starting data (5 teachers, 9 courses, sample ratings and
// 4 sample posts) to Firestore the first time the app runs.
class SeedRepository {
  static final SeedRepository instance = SeedRepository._();
  SeedRepository._();

  final FirebaseFirestore _db = FirebaseFirestore.instance;

  // Uploads teachers, courses, ratings and sample posts the first time.
  // If teachers already exist, it does nothing.
  Future<void> seedIfNeeded() async {
    try {
      final existing = await _db.collection('teachers').limit(1).get();
      if (existing.docs.isNotEmpty) return;

      final batch = _db.batch();

      // Teachers: document ids are teacher_1 ... teacher_5
      const teachers = [
        'Mr. Ali Sher Kashif',
        'Mr. Usman Ali',
        'Ms. Tahreem Saeed',
        'Mr. Fayez Afzaal',
        'Ms. Rimsha Rafiq',
      ];
      for (int i = 0; i < teachers.length; i++) {
        batch.set(_db.collection('teachers').doc('teacher_${i + 1}'), {
          'name': teachers[i],
          'order': i + 1,
        });
      }

      // Courses: document ids are course_1 ... course_9
      const courses = [
        {'name': 'Mobile Application Development', 'teacher': 1},
        {'name': 'Mobile Application Development Lab', 'teacher': 1},
        {'name': 'Object Oriented Programming', 'teacher': 2},
        {'name': 'OOP Lab', 'teacher': 2},
        {'name': 'Data Structures', 'teacher': 3},
        {'name': 'Data Structures Lab', 'teacher': 3},
        {'name': 'Programming Fundamentals', 'teacher': 4},
        {'name': 'Programming Fundamentals Lab', 'teacher': 4},
        {'name': 'Design and Analysis of Algorithms', 'teacher': 5},
      ];
      for (int i = 0; i < courses.length; i++) {
        batch.set(_db.collection('courses').doc('course_${i + 1}'), {
          'name': courses[i]['name'],
          'teacherId': 'teacher_${courses[i]['teacher']}',
          'order': i + 1,
        });
      }

      // Sample ratings for teachers
      const teacherRatings = {
        1: [5.0, 4.5, 4.0, 5.0],
        2: [4.0, 4.5, 4.0],
        3: [4.5, 5.0, 4.5, 4.0],
        4: [3.5, 4.0, 4.5],
        5: [4.0, 3.5, 4.0],
      };
      teacherRatings.forEach((teacherNo, list) {
        for (int j = 0; j < list.length; j++) {
          batch.set(_db.collection('ratings').doc('rating_t${teacherNo}_$j'), {
            'userId': 'sample',
            'teacherId': 'teacher_$teacherNo',
            'rating': list[j],
          });
        }
      });

      // Sample ratings for courses
      const courseRatings = {
        1: [4.5, 5.0, 4.0],
        2: [4.0, 4.5],
        3: [4.0, 4.5, 4.0],
        4: [4.5, 4.0],
        5: [4.5, 5.0, 4.0],
        6: [4.0, 4.5],
        7: [3.5, 4.0, 4.5],
        8: [4.0, 4.0],
        9: [3.5, 4.0, 3.5],
      };
      courseRatings.forEach((courseNo, list) {
        for (int j = 0; j < list.length; j++) {
          batch.set(_db.collection('ratings').doc('rating_c${courseNo}_$j'), {
            'userId': 'sample',
            'courseId': 'course_$courseNo',
            'rating': list[j],
          });
        }
      });

      // Sample posts
      final now = DateTime.now();
      final samplePosts = [
        {
          'anonymousId': 'anonymous20457',
          'content':
          'Data Structures lab is much easier if you practice linked lists a day before. Do not leave it for the last night!',
          'time': now.subtract(const Duration(minutes: 25)),
        },
        {
          'anonymousId': 'anonymous63812',
          'content':
          'OOP concepts finally made sense to me after building a small project. Highly recommend trying one.',
          'time': now.subtract(const Duration(hours: 3)),
        },
        {
          'anonymousId': 'anonymous91034',
          'content':
          'Does anyone have good tips for Programming Fundamentals quizzes? The loops questions are tricky.',
          'time': now.subtract(const Duration(hours: 8)),
        },
        {
          'anonymousId': 'anonymous37790',
          'content':
          'Mobile Application Development is fun, but start your Flutter assignments early so you have time to debug.',
          'time': now.subtract(const Duration(days: 1)),
        },
      ];
      for (int i = 0; i < samplePosts.length; i++) {
        batch.set(_db.collection('posts').doc('sample_${i + 1}'), {
          'userId': 'sample',
          'anonymousId': samplePosts[i]['anonymousId'],
          'content': samplePosts[i]['content'],
          'createdAt': Timestamp.fromDate(samplePosts[i]['time'] as DateTime),
        });
      }

      await batch.commit();
    } catch (e) {
      debugPrint('Seeding failed: $e');
    }
  }
}
