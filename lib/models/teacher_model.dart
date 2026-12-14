class TeacherModel {
  final String id;
  final String name;
  final double avgRating;
  final int ratingCount;
  final int courseCount;
  final String courseNames;

  TeacherModel({
    required this.id,
    required this.name,
    required this.avgRating,
    required this.ratingCount,
    required this.courseCount,
    required this.courseNames,
  });
}