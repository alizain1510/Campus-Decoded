import 'package:flutter/material.dart';

import '../../controllers/teacher_profile_controller.dart';
import '../../models/course_model.dart';
import '../../models/teacher_model.dart';
import '../../models/user_model.dart';
import '../../utils/app_colors.dart';
import '../widgets/rating_breakdown.dart';
import '../widgets/stat_box.dart';
import 'create_post_screen.dart';

// Teacher profile (opened from a teacher card on Explore): overall rating,
// star breakdown and the courses they teach. Data is in TeacherProfileController.
class TeacherProfileScreen extends StatefulWidget {
  final String teacherId;
  final String teacherName; // shown in the top bar while loading
  final UserModel user; // the logged-in user (for "Ask a Question")

  const TeacherProfileScreen({
    super.key,
    required this.teacherId,
    required this.teacherName,
    required this.user,
  });

  @override
  State<TeacherProfileScreen> createState() => _TeacherProfileScreenState();
}

class _TeacherProfileScreenState extends State<TeacherProfileScreen> {
  late final TeacherProfileController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TeacherProfileController(widget.teacherId);
    _controller.load();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  // Opens Create Post as its own page; it closes itself after posting
  void _askQuestion() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (pageContext) => Scaffold(
          appBar: _buildAppBar('Ask about ${widget.teacherName}'),
          body: CreatePostScreen(
            user: widget.user,
            onPosted: () => Navigator.pop(pageContext),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _controller,
      builder: (context, _) {
        final teacher = _controller.teacher;
        return Scaffold(
          appBar: _buildAppBar(teacher?.name ?? widget.teacherName),
          body: _buildBody(),
          // Pinned button at the bottom (only once the teacher has loaded)
          bottomNavigationBar: teacher == null ? null : _buildAskButton(),
        );
      },
    );
  }

  PreferredSizeWidget _buildAppBar(String title) {
    return AppBar(
      backgroundColor: AppColors.background,
      surfaceTintColor: Colors.transparent,
      foregroundColor: AppColors.textDark,
      elevation: 0,
      title: Text(
        title,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
      ),
    );
  }

  Widget _buildBody() {
    if (_controller.isLoading) {
      return const Center(child: CircularProgressIndicator());
    }
    final teacher = _controller.teacher;
    if (_controller.errorMessage != null || teacher == null) {
      return _buildError();
    }

    return RefreshIndicator(
      onRefresh: _controller.load, // pull down to refresh
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
        physics: const AlwaysScrollableScrollPhysics(),
        children: [
          _buildProfileCard(teacher),
          const SizedBox(height: 20),
          _buildCoursesHeader(),
          if (_controller.courses.isEmpty)
            const Text(
              'No courses listed for this teacher.',
              style: TextStyle(color: AppColors.textGrey),
            )
          else
            for (int i = 0; i < _controller.courses.length; i++)
              _buildCourseRow(_controller.courses[i], i),
        ],
      ),
    );
  }

  // ---------------- PROFILE CARD ----------------

  Widget _buildProfileCard(TeacherModel teacher) {
    final programs = _controller.programs;
    final subtitle = [
      'CUI Sahiwal',
      if (programs.isNotEmpty) programs.join(' / '),
    ].join(' · ');

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: _cardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              // Initials in a green circle with a light green ring
              Container(
                width: 64,
                height: 64,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: AppColors.primary,
                  shape: BoxShape.circle,
                  border: Border.all(color: AppColors.primaryFixed, width: 2),
                ),
                child: Text(
                  teacher.initials,
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      teacher.name,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: AppColors.textDark,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        const Icon(
                          Icons.school_outlined,
                          size: 15,
                          color: AppColors.textMedium,
                        ),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            subtitle,
                            style: const TextStyle(
                              fontSize: 13,
                              color: AppColors.textMedium,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          // Two boxes side by side, both as tall as the taller one
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: StatBox(
                    label: 'Overall Rating',
                    icon: Icons.star_border,
                    value: teacher.ratingCount == 0
                        ? '–'
                        : teacher.avgRating.toStringAsFixed(1),
                    valueSuffix: '/ 5.0',
                    caption: _ratingsText(teacher.ratingCount),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: StatBox(
                    label: 'Courses',
                    icon: Icons.menu_book_outlined,
                    value: '${teacher.courseCount}',
                    caption: teacher.courseCount == 1
                        ? 'course taught'
                        : 'courses taught',
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          RatingBreakdown(starCounts: _controller.starCounts),
        ],
      ),
    );
  }

  String _ratingsText(int count) {
    if (count == 0) return 'No ratings yet';
    return count == 1 ? '1 rating' : '$count ratings';
  }

  // ---------------- COURSES ----------------

  Widget _buildCoursesHeader() {
    final count = _controller.courses.length;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        children: [
          const Expanded(
            child: Text(
              'Courses Instructed',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: AppColors.textDark,
              ),
            ),
          ),
          Text(
            count == 1 ? '1 course' : '$count courses',
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: AppColors.primaryDark,
            ),
          ),
        ],
      ),
    );
  }

  // One course: "C1" badge, name, Theory/Lab chip and details
  Widget _buildCourseRow(CourseModel course, int index) {
    final isFirst = index == 0;
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(14),
      decoration: _cardDecoration(),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 36,
            height: 36,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: isFirst
                  ? AppColors.primaryDark
                  : AppColors.surfaceContainerHigh,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              'C${index + 1}',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.bold,
                color: isFirst ? Colors.white : AppColors.textMedium,
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 6,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      course.name,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                        color: AppColors.textDark,
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.primaryFixed,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        course.typeLabel,
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: AppColors.onPrimaryFixed,
                        ),
                      ),
                    ),
                  ],
                ),
                if (course.details.isNotEmpty) ...[
                  const SizedBox(height: 3),
                  Text(
                    course.details,
                    style: const TextStyle(
                      fontSize: 13,
                      color: AppColors.textMedium,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ---------------- BUTTON & STATES ----------------

  Widget _buildAskButton() {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
        child: ElevatedButton.icon(
          onPressed: _askQuestion,
          icon: const Icon(Icons.lock_outline, size: 20),
          label: Text(
            'Ask an Anonymous Question about ${widget.teacherName}',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
        ),
      ),
    );
  }

  Widget _buildError() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.cloud_off, size: 40, color: AppColors.outline),
            const SizedBox(height: 12),
            Text(
              _controller.errorMessage ?? 'Something went wrong.',
              textAlign: TextAlign.center,
              style: const TextStyle(color: AppColors.textMedium),
            ),
            const SizedBox(height: 16),
            OutlinedButton(
              onPressed: _controller.retry,
              child: const Text('Try Again'),
            ),
          ],
        ),
      ),
    );
  }

  BoxDecoration _cardDecoration() {
    return BoxDecoration(
      color: AppColors.white,
      borderRadius: BorderRadius.circular(12),
      boxShadow: const [
        BoxShadow(
          color: Color(0x0A202923),
          blurRadius: 3,
          offset: Offset(0, 1),
        ),
      ],
    );
  }
}
