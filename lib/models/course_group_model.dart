import 'course_model.dart';

// All the teachers who teach one course, e.g. "Web Technologies" (6 teachers).
// Explore shows one card per group.
class CourseGroupModel {
  final String name;
  final List<CourseModel> offerings; // one per teacher
  final double avgRating; // average of every rating of every offering
  final int ratingCount;

  CourseGroupModel({
    required this.name,
    required this.offerings,
    required this.avgRating,
    required this.ratingCount,
  });

  int get instructorCount => offerings.map((o) => o.teacherId).toSet().length;

  List<String> get teacherNames => offerings.map((o) => o.teacherName).toList();

  // e.g. ['BCS', 'BSE']
  List<String> get programs {
    final all = <String>{};
    for (final offering in offerings) {
      all.addAll(offering.programs);
    }
    return all.toList()..sort();
  }

  // 'Theory', 'Lab' or 'Theory & Lab' for the whole course
  String get typeLabel {
    final hasTheory = offerings.any((o) => o.typeLabel.contains('Theory'));
    final hasLab = offerings.any((o) => o.typeLabel.contains('Lab'));
    if (hasTheory && hasLab) return 'Theory & Lab';
    return hasLab ? 'Lab' : 'Theory';
  }

  // The highest estimated credit hours of any offering (null if unknown)
  int? get estimatedCreditHours {
    int? best;
    for (final offering in offerings) {
      final hours = offering.estimatedCreditHours;
      if (hours != null && (best == null || hours > best)) best = hours;
    }
    return best;
  }
}
