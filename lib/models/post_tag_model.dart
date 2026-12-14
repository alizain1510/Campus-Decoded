// What a post is about: a teacher, a course, both, or nothing.
// Saved on the post as teacherId / teacherName / courseName.
// The names are saved too, so the feed can show the tags without
// reading the teachers collection again.
class PostTagModel {
  final String? teacherId;
  final String? teacherName;
  final String? courseName; // courses are grouped by name (see Explore)

  const PostTagModel({this.teacherId, this.teacherName, this.courseName});

  bool get hasTeacher => teacherId != null && teacherName != null;
  bool get hasCourse => courseName != null;
  bool get isEmpty => !hasTeacher && !hasCourse;

  // e.g. "Dr. Ali Khan", "Web Technologies" or "Dr. Ali Khan · Web Technologies"
  String get label {
    return [
      if (hasTeacher) teacherName!,
      if (hasCourse) courseName!,
    ].join(' · ');
  }

  // The fields added to a new post document (nothing when there is no tag)
  Map<String, dynamic> toMap() {
    return {
      if (hasTeacher) 'teacherId': teacherId,
      if (hasTeacher) 'teacherName': teacherName,
      if (hasCourse) 'courseName': courseName,
    };
  }

  // Reads the tag from a post document's fields (old posts have none)
  factory PostTagModel.fromMap(Map<String, dynamic> data) {
    return PostTagModel(
      teacherId: data['teacherId'] as String?,
      teacherName: data['teacherName'] as String?,
      courseName: data['courseName'] as String?,
    );
  }
}
