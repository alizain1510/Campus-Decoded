import 'package:flutter/foundation.dart';

// The extra (optional) questions a student answers when rating, besides the
// stars: strictness, workload, marks, ...
// They are saved as plain fields in the same "ratings" document.

// One question answered on a 1 to 5 scale, e.g. Strictness.
class RatingFactor {
  final String key; // the Firestore field name, e.g. 'strictness'
  final String title; // e.g. 'Strictness'
  final String hint; // what it means, shown under the title in the sheet
  final List<String> labels; // labels[0] is 1 ... labels[4] is 5

  const RatingFactor({
    required this.key,
    required this.title,
    required this.hint,
    required this.labels,
  });

  // e.g. 4 -> 'Strict'
  String labelOf(int level) => labels[level.clamp(1, 5) - 1];

  static const strictness = RatingFactor(
    key: 'strictness',
    title: 'Strictness',
    hint: 'Attendance, deadlines and grading',
    labels: ['Very lenient', 'Lenient', 'Moderate', 'Strict', 'Very strict'],
  );

  static const clarity = RatingFactor(
    key: 'clarity',
    title: 'Teaching clarity',
    hint: 'How well the topics are explained',
    labels: ['Very unclear', 'Unclear', 'Okay', 'Clear', 'Very clear'],
  );

  static const workload = RatingFactor(
    key: 'workload',
    title: 'Workload',
    hint: 'Assignments, quizzes and projects',
    labels: ['Very light', 'Light', 'Moderate', 'Heavy', 'Very heavy'],
  );

  static const complexity = RatingFactor(
    key: 'complexity',
    title: 'Complexity',
    hint: 'How hard the content is to understand',
    labels: ['Very easy', 'Easy', 'Moderate', 'Hard', 'Very hard'],
  );

  static const all = [strictness, clarity, workload, complexity];
}

// Marks ranges a student can pick (out of 100). The same text is saved in
// Firestore, and firestore.rules only accepts these values.
const List<String> marksRanges = [
  '90+',
  '80-89',
  '70-79',
  '60-69',
  '50-59',
  'Under 50',
];

// Is the rating about a teacher or a course? Each asks different questions.
enum RatingKind {
  teacher,
  course;

  List<RatingFactor> get factors => this == teacher
      ? const [
          RatingFactor.strictness,
          RatingFactor.clarity,
          RatingFactor.workload,
        ]
      : const [RatingFactor.complexity, RatingFactor.workload];

  String get marksQuestion => this == teacher
      ? 'Marks you got from this teacher'
      : 'Marks you got in this course';

  String get recommendQuestion => this == teacher
      ? 'Would you take this teacher again?'
      : 'Would you recommend this course?';

  // Profile summary row, e.g. "Would take again  75%"
  String get recommendTitle =>
      this == teacher ? 'Would take again' : 'Would recommend';

  // Chip on a review card
  String recommendChip(bool yes) {
    if (this == teacher) {
      return yes ? 'Would take again' : 'Would not take again';
    }
    return yes ? 'Recommends' : 'Does not recommend';
  }
}

// One student's answers. Every answer is optional.
class RatingDetails {
  final Map<String, int> levels; // e.g. {'strictness': 4, 'workload': 3}
  final String? marks; // one of marksRanges
  final bool? recommend; // would take again / would recommend

  const RatingDetails({this.levels = const {}, this.marks, this.recommend});

  bool get isEmpty => levels.isEmpty && marks == null && recommend == null;

  // Read from a ratings document; unknown or broken values are skipped
  factory RatingDetails.fromMap(Map<String, dynamic> data) {
    final levels = <String, int>{};
    for (final factor in RatingFactor.all) {
      final value = data[factor.key];
      if (value is num && value >= 1 && value <= 5) {
        levels[factor.key] = value.toInt();
      }
    }
    final marks = data['marks'];
    final recommend = data['recommend'];
    return RatingDetails(
      levels: levels,
      marks: marks is String && marksRanges.contains(marks) ? marks : null,
      recommend: recommend is bool ? recommend : null,
    );
  }

  // Only the answered questions are saved
  Map<String, dynamic> toMap() {
    return {
      ...levels,
      if (marks != null) 'marks': marks,
      if (recommend != null) 'recommend': recommend,
    };
  }

  bool sameAs(RatingDetails other) {
    return mapEquals(levels, other.levels) &&
        marks == other.marks &&
        recommend == other.recommend;
  }
}
