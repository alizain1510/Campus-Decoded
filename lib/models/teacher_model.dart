class TeacherModel {
  final String id;
  final String name;
  final double avgRating;
  final int ratingCount;
  final List<String> courseNames; // names of the courses this teacher teaches

  TeacherModel({
    required this.id,
    required this.name,
    required this.avgRating,
    required this.ratingCount,
    required this.courseNames,
  });

  int get courseCount => courseNames.length;

  String get initials => initialsOf(name);

  // "Dr. Muhammad Farhan" -> "MF" (titles like Dr., Mr., Ms. are skipped)
  static String initialsOf(String name) {
    const titles = ['dr', 'mr', 'ms', 'mrs', 'engr', 'prof', 'sir'];
    final words = name
        .split(RegExp(r'[\s.]+'))
        .where((w) => w.isNotEmpty && !titles.contains(w.toLowerCase()))
        .toList();
    if (words.isEmpty) return '?';
    if (words.length == 1) return words.first[0].toUpperCase();
    return (words[0][0] + words[1][0]).toUpperCase();
  }
}
