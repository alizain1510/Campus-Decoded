// One course taught by one teacher (one row of the teachers/courses CSV).
// The same course name can appear several times with different teachers;
// CourseGroupModel puts those together.
class CourseModel {
  final String id;
  final String name;
  final String teacherId;
  final String teacherName;
  final double avgRating;
  final int ratingCount;

  // Extra details from the CSV (missing on the old demo courses)
  final String? type; // 'Theory', 'Lab' or 'Theory & Lab'
  final List<String> programs; // e.g. ['BCS', 'BSE']
  final List<int> semesters; // e.g. [5]
  final int? estimatedCreditHours;

  CourseModel({
    required this.id,
    required this.name,
    required this.teacherId,
    required this.teacherName,
    required this.avgRating,
    required this.ratingCount,
    this.type,
    this.programs = const [],
    this.semesters = const [],
    this.estimatedCreditHours,
  });

  // A course is a lab if its name contains "Lab" (used by the old demo courses)
  bool get isLab => name.contains('Lab');

  // 'Theory', 'Lab' or 'Theory & Lab'
  String get typeLabel => type ?? (isLab ? 'Lab' : 'Theory');
}
