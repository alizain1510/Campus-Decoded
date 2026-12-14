class CourseModel {
  final String id;
  final String name;
  final String teacherName;
  final double avgRating;
  final int ratingCount;

  CourseModel({
    required this.id,
    required this.name,
    required this.teacherName,
    required this.avgRating,
    required this.ratingCount,
  });

  // A course is a lab if its name contains "Lab"
  bool get isLab => name.contains('Lab');
}