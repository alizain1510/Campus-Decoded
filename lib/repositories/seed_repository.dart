import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

// Uploads the starting data to Firestore: the old demo data (5 teachers,
// 9 courses, sample ratings and 4 sample posts) and the real teachers and
// courses from the CSV file. Nothing is ever overwritten.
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

      // Sample ratings go in their own batch: the ratings rule only lets a
      // student write their OWN rating, so in a new Firebase project these
      // userId 'sample' ratings are refused. The rest is still uploaded.
      final ratingsBatch = _db.batch();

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
          ratingsBatch.set(
            _db.collection('ratings').doc('rating_t${teacherNo}_$j'),
            {
              'userId': 'sample',
              'teacherId': 'teacher_$teacherNo',
              'rating': list[j],
            },
          );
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
          ratingsBatch.set(
            _db.collection('ratings').doc('rating_c${courseNo}_$j'),
            {
              'userId': 'sample',
              'courseId': 'course_$courseNo',
              'rating': list[j],
            },
          );
        }
      });

      // Sample posts
      final now = DateTime.now();
      final samplePosts = [
        {
          'anonymousId': 'anonymous20457',
          'content': 'Data Structures lab is much easier if you practice linked lists a day before. Do not leave it for the last night!',
          'time': now.subtract(const Duration(minutes: 25)),
        },
        {
          'anonymousId': 'anonymous63812',
          'content': 'OOP concepts finally made sense to me after building a small project. Highly recommend trying one.',
          'time': now.subtract(const Duration(hours: 3)),
        },
        {
          'anonymousId': 'anonymous91034',
          'content': 'Does anyone have good tips for Programming Fundamentals quizzes? The loops questions are tricky.',
          'time': now.subtract(const Duration(hours: 8)),
        },
        {
          'anonymousId': 'anonymous37790',
          'content': 'Mobile Application Development is fun, but start your Flutter assignments early so you have time to debug.',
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
      try {
        await ratingsBatch.commit();
      } catch (e) {
        debugPrint('Sample ratings not uploaded (not allowed by rules): $e');
      }
    } catch (e) {
      debugPrint('Seeding failed: $e');
    }
  }

  // ---------------- REAL TEACHERS & COURSES (from the CSV) ----------------

  static const String _csvPath = 'assets/data/teachers_courses.csv';

  // Adds the real teachers and courses from assets/data/teachers_courses.csv.
  // It only CREATES what is missing (the rules do not allow changing
  // existing teachers/courses), so the old demo data stays as it is.
  // Rows whose teacher is a placeholder like "CS TBD1" are skipped.
  Future<void> importCsvIfNeeded() async {
    try {
      final rows = _parseCsv(await rootBundle.loadString(_csvPath));
      if (rows.isEmpty) return;

      // Quick check (1 read): if the last row is already in Firestore,
      // the import has been done before.
      final last = rows.last;
      final lastId = _courseId(last.teacherName, last.courseName);
      final marker = await _db.collection('courses').doc(lastId).get();
      if (marker.exists) return;

      // Read what is already there, so we never write over it
      final teacherSnap = await _db.collection('teachers').get();
      final courseSnap = await _db.collection('courses').get();

      // teacher name (lower case) -> teacher id, e.g. 'mr. usman ali' -> 'teacher_2'
      final teacherIds = <String, String>{
        for (final doc in teacherSnap.docs)
          (doc.data()['name'] as String).trim().toLowerCase(): doc.id,
      };
      // 'course name|teacherId' for every course that already exists
      final existingCourses = <String>{
        for (final doc in courseSnap.docs)
          '${(doc.data()['name'] as String).trim().toLowerCase()}|${doc.data()['teacherId']}',
      };

      final newTeachers = <String, Map<String, dynamic>>{}; // id -> data
      final newCourses = <String, Map<String, dynamic>>{}; // id -> data
      var nextOrder = teacherSnap.size + courseSnap.size + 1;

      for (final row in rows) {
        final nameKey = row.teacherName.toLowerCase();
        var teacherId = teacherIds[nameKey];
        if (teacherId == null) {
          teacherId = 't_${_slug(row.teacherName)}';
          teacherIds[nameKey] = teacherId;
          newTeachers[teacherId] = {
            'name': row.teacherName,
            'order': nextOrder++,
          };
        }

        final courseKey = '${row.courseName.toLowerCase()}|$teacherId';
        if (existingCourses.contains(courseKey)) continue; // demo course
        existingCourses.add(courseKey);

        newCourses[_courseId(row.teacherName, row.courseName)] = {
          'name': row.courseName,
          'teacherId': teacherId,
          'order': nextOrder++,
          'type': row.type,
          'programs': row.programs,
          'semesters': row.semesters,
          if (row.estimatedCreditHours != null)
            'estimatedCreditHours': row.estimatedCreditHours,
        };
      }

      // A batch can hold at most 500 writes, so write in groups of 400
      final writes = [
        for (final e in newTeachers.entries)
          MapEntry(_db.collection('teachers').doc(e.key), e.value),
        for (final e in newCourses.entries)
          MapEntry(_db.collection('courses').doc(e.key), e.value),
      ];
      for (var start = 0; start < writes.length; start += 400) {
        final batch = _db.batch();
        for (final write in writes.skip(start).take(400)) {
          batch.set(write.key, write.value);
        }
        await batch.commit();
      }
      debugPrint(
        'CSV import: ${newTeachers.length} teachers, '
        '${newCourses.length} courses added',
      );
    } catch (e) {
      debugPrint('CSV import failed: $e');
    }
  }

  // Turns the CSV text into rows (placeholder "TBD" teachers are skipped).
  // Columns: teacher_name, course_name, course_code, type, program,
  //          semester, credit_hours, estimated_credit_hours
  List<_CsvRow> _parseCsv(String text) {
    final rows = <_CsvRow>[];
    final lines = text.split('\n').skip(1); // skip the header line
    for (final line in lines) {
      final cells = line.split(',').map((c) => c.trim()).toList();
      if (cells.length < 8 || cells[0].isEmpty || cells[1].isEmpty) continue;
      if (cells[0].contains('TBD')) continue;

      rows.add(
        _CsvRow(
          teacherName: cells[0],
          courseName: cells[1],
          type: cells[3],
          programs: _splitList(cells[4]),
          semesters: _splitList(cells[5])
              .map(int.tryParse)
              .whereType<int>()
              .toList(),
          estimatedCreditHours: int.tryParse(cells[7]),
        ),
      );
    }
    return rows;
  }

  // "BCS; BSE" -> ['BCS', 'BSE']
  List<String> _splitList(String value) =>
      value.split(';').map((v) => v.trim()).where((v) => v.isNotEmpty).toList();

  // "Mr. Usman Ali" -> "mr_usman_ali"
  String _slug(String text) => text
      .toLowerCase()
      .replaceAll(RegExp(r'[^a-z0-9]+'), '_')
      .replaceAll(RegExp(r'^_+|_+$'), '');

  // Document id of a new course, e.g. "c_mr_usman_ali__object_oriented_programming"
  String _courseId(String teacherName, String courseName) =>
      'c_${_slug(teacherName)}__${_slug(courseName)}';
}

// One line of the CSV file
class _CsvRow {
  final String teacherName;
  final String courseName;
  final String type;
  final List<String> programs;
  final List<int> semesters;
  final int? estimatedCreditHours;

  _CsvRow({
    required this.teacherName,
    required this.courseName,
    required this.type,
    required this.programs,
    required this.semesters,
    required this.estimatedCreditHours,
  });
}
