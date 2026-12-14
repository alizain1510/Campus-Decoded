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

  // Builds a course from a Firestore document's fields (plus its 'id').
  // Ratings come from the separate "ratings" collection.
  factory CourseModel.fromMap(
    Map<String, dynamic> data, {
    required String teacherName,
    List<double> ratings = const [],
  }) {
    return CourseModel(
      id: data['id'] as String,
      name: data['name'] as String,
      teacherId: data['teacherId'] as String? ?? '',
      teacherName: teacherName,
      avgRating: ratings.isEmpty
          ? 0
          : ratings.reduce((a, b) => a + b) / ratings.length,
      ratingCount: ratings.length,
      type: data['type'] as String?,
      programs: List<String>.from(data['programs'] ?? const []),
      semesters: List<int>.from(data['semesters'] ?? const []),
      estimatedCreditHours: data['estimatedCreditHours'] as int?,
    );
  }

  // e.g. "BCS / BSE · Semester 5 · Est. 3 credit hours"
  String get details {
    return [
      if (programs.isNotEmpty) programs.join(' / '),
      if (semesters.isNotEmpty)
        '${semesters.length == 1 ? 'Semester' : 'Semesters'} '
            '${semesters.join(', ')}',
      if (estimatedCreditHours != null)
        'Est. $estimatedCreditHours credit hours',
    ].join(' · ');
  }

  // A course is a lab if its name contains "Lab" (used by the old demo courses)
  bool get isLab => name.contains('Lab');

  // 'Theory', 'Lab' or 'Theory & Lab'
  String get typeLabel => type ?? (isLab ? 'Lab' : 'Theory');
}
