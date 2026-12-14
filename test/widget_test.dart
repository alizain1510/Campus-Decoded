// Small tests for code that does not need Firebase.
// Run them with:  flutter test
import 'package:campus_decoded/models/course_group_model.dart';
import 'package:campus_decoded/models/course_model.dart';
import 'package:campus_decoded/models/teacher_model.dart';
import 'package:campus_decoded/utils/rating_utils.dart';
import 'package:campus_decoded/utils/validators.dart';
import 'package:flutter_test/flutter_test.dart';

TeacherModel teacher(String name) => TeacherModel(
  id: 'x',
  name: name,
  avgRating: 0,
  ratingCount: 0,
  courseNames: const [],
);

CourseModel offering(
  String teacherId,
  String type,
  List<String> programs,
  int? hours,
) => CourseModel(
  id: 'c_$teacherId',
  name: 'Web Technologies',
  teacherId: teacherId,
  teacherName: teacherId,
  avgRating: 0,
  ratingCount: 0,
  type: type,
  programs: programs,
  estimatedCreditHours: hours,
);

void main() {
  group('Validators', () {
    test('only university emails can register', () {
      expect(
        Validators.isUniversityEmail('fa22-bcs-001@students.cuisahiwal.edu.pk'),
        isTrue,
      );
      expect(
        Validators.isUniversityEmail('ALI@Students.CUISahiwal.edu.pk'),
        isTrue,
      );
      expect(Validators.isUniversityEmail('ali@gmail.com'), isFalse);
      expect(
        Validators.isUniversityEmail('@students.cuisahiwal.edu.pk'),
        isFalse,
      );
    });

    test('posts need at least 5 characters', () {
      expect(Validators.postContent('   '), isNotNull);
      expect(Validators.postContent('abcd'), isNotNull);
      expect(Validators.postContent('abcde'), isNull);
    });
  });

  group('TeacherModel.initials', () {
    test('skips titles like Dr. and Mr.', () {
      expect(teacher('Dr. Muhammad Farhan').initials, 'MF');
      expect(teacher('Mr. Usman Ali').initials, 'UA');
      expect(teacher('Engr. Sohaib').initials, 'S');
      expect(teacher('Hassan Iqbal').initials, 'HI');
    });
  });

  group('CourseModel', () {
    test('fromMap reads the CSV fields and works out the average', () {
      final course = CourseModel.fromMap(
        {
          'id': 'c1',
          'name': 'Operating Systems',
          'teacherId': 't1',
          'type': 'Theory & Lab',
          'programs': ['BCS'],
          'semesters': [5],
          'estimatedCreditHours': 3,
        },
        teacherName: 'Ms. Huma Nisar',
        ratings: [4.0, 5.0],
      );
      expect(course.avgRating, 4.5);
      expect(course.ratingCount, 2);
      expect(course.details, 'BCS · Semester 5 · Est. 3 credit hours');
    });

    test('old demo courses without CSV fields still work', () {
      final course = CourseModel.fromMap({
        'id': 'course_2',
        'name': 'OOP Lab',
        'teacherId': 'teacher_2',
      }, teacherName: 'Mr. Usman Ali');
      expect(course.typeLabel, 'Lab');
      expect(course.details, '');
      expect(course.avgRating, 0);
    });
  });

  group('CourseGroupModel', () {
    test('combines the teachers of one course', () {
      final group = CourseGroupModel(
        name: 'Web Technologies',
        offerings: [
          offering('t1', 'Theory & Lab', ['BCS'], 3),
          offering('t2', 'Lab', ['BCS'], 1),
          offering('t3', 'Theory & Lab', ['BSE', 'BCS'], 3),
        ],
        avgRating: 0,
        ratingCount: 0,
      );
      expect(group.instructorCount, 3);
      expect(group.programs, ['BCS', 'BSE']);
      expect(group.typeLabel, 'Theory & Lab');
      expect(group.estimatedCreditHours, 3);
    });

    test('a lab-only course is labelled Lab', () {
      final group = CourseGroupModel(
        name: 'X',
        offerings: [
          offering('t1', 'Lab', ['BCS'], 1),
        ],
        avgRating: 0,
        ratingCount: 0,
      );
      expect(group.typeLabel, 'Lab');
    });
  });

  group('Rating helpers', () {
    test('average is 0 with no ratings', () {
      expect(averageRating([]), 0);
      expect(averageRating([4, 5, 3]), 4);
    });

    test('stars are counted with half ratings rounded up', () {
      // index 0 = 5 stars ... index 4 = 1 star
      expect(countStars([5, 4.5, 3.5, 1, 0.5]), [2, 1, 0, 0, 2]);
    });

    test('ratings text', () {
      expect(ratingsText(0), 'No ratings yet');
      expect(ratingsText(1), '1 rating');
      expect(ratingsText(7), '7 ratings');
    });
  });
}
