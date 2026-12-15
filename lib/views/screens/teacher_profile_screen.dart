import 'package:flutter/material.dart';

import '../../controllers/teacher_profile_controller.dart';
import '../../models/course_model.dart';
import '../../models/post_model.dart';
import '../../models/report_model.dart';
import '../../models/post_tag_model.dart';
import '../../models/rating_details_model.dart';
import '../../models/teacher_model.dart';
import '../../models/user_model.dart';
import '../../utils/app_colors.dart';
import '../../utils/error_text.dart';
import '../../utils/app_theme.dart';
import '../../utils/rating_utils.dart';
import '../widgets/error_retry.dart';
import '../widgets/page_app_bar.dart';
import '../widgets/profile_action_bar.dart';
import '../widgets/rating_breakdown.dart';
import '../widgets/rating_factors_card.dart';
import '../widgets/rating_sheet.dart';
import '../widgets/reviews_section.dart';
import '../widgets/segmented_tabs.dart';
import '../widgets/stat_box.dart';
import '../widgets/tagged_posts_section.dart';
import '../widgets/report_sheet.dart';
import 'course_profile_screen.dart';
import 'create_post_screen.dart';
import 'post_details_screen.dart';

// Teacher profile (opened from Explore or a course profile): overall rating,
// star breakdown and the courses they teach. Data is in TeacherProfileController.
class TeacherProfileScreen extends StatefulWidget {
  final String teacherId;
  final String teacherName; // shown in the top bar while loading
  final UserModel user; // the logged-in user (for "Ask a Question")

  // Set when opened from a course profile, so tapping that same course
  // goes back instead of opening it a second time
  final String? fromCourseName;

  const TeacherProfileScreen({
    super.key,
    required this.teacherId,
    required this.teacherName,
    required this.user,
    this.fromCourseName,
  });

  @override
  State<TeacherProfileScreen> createState() => _TeacherProfileScreenState();
}

class _TeacherProfileScreenState extends State<TeacherProfileScreen> {
  late final TeacherProfileController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TeacherProfileController(widget.teacherId, user: widget.user);
    _controller.load();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _openCourse(String courseName) {
    // We came from this course's page: just go back to it
    if (courseName == widget.fromCourseName) {
      Navigator.pop(context);
      return;
    }
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => CourseProfileScreen(
          courseName: courseName,
          user: widget.user,
          fromTeacherId: widget.teacherId,
        ),
      ),
    );
  }

  void _openPost(PostModel post) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => PostDetailsScreen(
          post: post,
          user: widget.user,
          fromTeacherId: widget.teacherId,
        ),
      ),
    );
  }

  // Opens the stars sheet; saves, changes or removes my rating
  Future<void> _rate() async {
    final result = await showModalBottomSheet<RatingResult>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (_) => RatingSheet(
        title: 'Review ${widget.teacherName}',
        kind: RatingKind.teacher,
        targets: [
          RatingTarget(
            id: widget.teacherId,
            title: widget.teacherName,
            myRating: _controller.myStars,
            myReview: _controller.myReview?.review ?? '',
            myDetails: _controller.myReview?.details ?? const RatingDetails(),
          ),
        ],
      ),
    );
    if (result == null || !mounted) return; // sheet closed

    try {
      await _controller.saveMyRating(
        result.stars,
        result.review,
        result.details,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            result.stars == null ? 'Review removed' : 'Review saved',
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not save rating. ${errorText(e)}')),
      );
    }
  }

  // Create Post with this teacher already tagged; the posts list is
  // reloaded afterwards so the new post shows up
  void _askQuestion() {
    openAskPage(
      context,
      widget.user,
      PostTagModel(
        teacherId: widget.teacherId,
        teacherName: widget.teacherName,
      ),
      onPosted: _controller.load,
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _controller,
      builder: (context, _) {
        final teacher = _controller.teacher;
        return Scaffold(
          appBar: PageAppBar(title: teacher?.name ?? widget.teacherName),
          body: _buildBody(),
          // Pinned button at the bottom (only once the teacher has loaded)
          bottomNavigationBar: teacher == null ? null : _buildAskButton(),
        );
      },
    );
  }

  Widget _buildBody() {
    if (_controller.isLoading) {
      return const Center(child: CircularProgressIndicator());
    }
    final teacher = _controller.teacher;
    if (_controller.errorMessage != null || teacher == null) {
      return ErrorRetry(
        message: _controller.errorMessage ?? 'Something went wrong.',
        onRetry: _controller.retry,
      );
    }

    return RefreshIndicator(
      onRefresh: _controller.load, // pull down to refresh
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
        physics: const AlwaysScrollableScrollPhysics(),
        children: [
          _buildProfileCard(teacher),
          RatingFactorsCard(
            kind: RatingKind.teacher,
            details: _controller.details,
          ),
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
          const SizedBox(height: 20),
          // Posts / Reviews tabs (Stitch design)
          SegmentedTabs(
            labels: [
              'Posts (${_controller.posts.length})',
              'Reviews (${_controller.reviews.length})',
            ],
            selectedIndex: _controller.tabIndex,
            onChanged: _controller.selectTab,
          ),
          const SizedBox(height: 12),
          if (_controller.tabIndex == 1)
            ReviewsSection(
              reviews: _controller.reviews,
              userId: widget.user.id,
              onReport: (review) => reportContent(
                context,
                widget.user,
                ReportTarget.review(review),
              ),
              emptyText:
                  'No reviews of ${teacher.name} yet. Tap '
                  '"Review" below to rate and review anonymously.',
            )
          else
            TaggedPostsSection(
              title: 'Posts about ${teacher.name}',
              posts: _controller.posts,
              user: widget.user,
              emptyText:
                  'No posts about ${teacher.name} yet. Ask the first '
                  'anonymous question below.',
              // every post here is about this teacher, so only the
              // course tag opens another page
              onCourseTap: (post) => _openCourse(post.tag.courseName!),
              onPostTap: _openPost,
            ),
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
      decoration: AppTheme.cardDecoration(),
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
                    caption: ratingsText(teacher.ratingCount),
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

  // One course: "C1" badge, name, Theory/Lab chip and details.
  // Tapping it opens the course profile.
  Widget _buildCourseRow(CourseModel course, int index) {
    final isFirst = index == 0;
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: AppTheme.cardDecoration(),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: () => _openCourse(course.name),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: _buildCourseRowContent(course, isFirst, index),
          ),
        ),
      ),
    );
  }

  Widget _buildCourseRowContent(CourseModel course, bool isFirst, int index) {
    return Row(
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
        const Icon(Icons.chevron_right, color: AppColors.outline),
      ],
    );
  }

  // ---------------- BUTTON ----------------

  Widget _buildAskButton() {
    final myRating = _controller.myStars;
    return ProfileActionBar(
      rateLabel: myRating == null ? 'Review' : 'You: $myRating★',
      onRate: _controller.isSavingRating ? null : _rate,
      onAsk: _askQuestion,
    );
  }
}
