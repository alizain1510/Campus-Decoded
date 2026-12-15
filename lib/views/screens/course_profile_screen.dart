import 'package:flutter/material.dart';

import '../../controllers/course_profile_controller.dart';
import '../../models/course_group_model.dart';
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
import 'create_post_screen.dart';
import 'post_details_screen.dart';
import 'teacher_profile_screen.dart';

// Course profile (opened from a course card on Explore or a course on a
// teacher profile): the course's overall rating and every teacher who
// teaches it. Data is in CourseProfileController.
class CourseProfileScreen extends StatefulWidget {
  final String courseName;
  final UserModel user; // the logged-in user (for "Ask a Question")

  // Set when opened from a teacher profile, so tapping that same teacher
  // goes back instead of opening their profile a second time
  final String? fromTeacherId;

  const CourseProfileScreen({
    super.key,
    required this.courseName,
    required this.user,
    this.fromTeacherId,
  });

  @override
  State<CourseProfileScreen> createState() => _CourseProfileScreenState();
}

class _CourseProfileScreenState extends State<CourseProfileScreen> {
  late final CourseProfileController _controller;

  @override
  void initState() {
    super.initState();
    _controller = CourseProfileController(widget.courseName, user: widget.user);
    _controller.load();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _openTeacher(String teacherId, String teacherName) {
    // We came from this teacher's page: just go back to it
    if (teacherId == widget.fromTeacherId) {
      Navigator.pop(context);
      return;
    }
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => TeacherProfileScreen(
          teacherId: teacherId,
          teacherName: teacherName,
          user: widget.user,
          fromCourseName: widget.courseName,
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
          fromCourseName: widget.courseName,
        ),
      ),
    );
  }

  // Opens the stars sheet: the student picks the teacher they took the
  // course with (if there are several), then gives 1 to 5 stars
  Future<void> _rate() async {
    final offerings = _controller.course?.offerings ?? const <CourseModel>[];
    if (offerings.isEmpty) return;
    final result = await showModalBottomSheet<RatingResult>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (_) => RatingSheet(
        title: 'Review ${widget.courseName}',
        kind: RatingKind.course,
        pickLabel: 'Which teacher did you take it with?',
        targets: [
          for (final offering in offerings)
            RatingTarget(
              id: offering.id,
              title: offering.teacherName,
              subtitle: offering.typeLabel,
              myRating: _controller.myReviewOf(offering.id)?.stars,
              myReview: _controller.myReviewOf(offering.id)?.review ?? '',
              myDetails:
                  _controller.myReviewOf(offering.id)?.details ??
                  const RatingDetails(),
            ),
        ],
      ),
    );
    if (result == null || !mounted) return; // sheet closed

    try {
      await _controller.saveMyRating(
        result.targetId,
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

  // Create Post with this course already tagged; the posts list is
  // reloaded afterwards so the new post shows up
  void _askQuestion() {
    openAskPage(
      context,
      widget.user,
      PostTagModel(courseName: widget.courseName),
      onPosted: _controller.load,
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _controller,
      builder: (context, _) {
        return Scaffold(
          appBar: const PageAppBar(title: 'Course Profile'),
          body: _buildBody(),
          // Pinned button at the bottom (only once the course has loaded)
          bottomNavigationBar: _controller.course == null
              ? null
              : _buildAskButton(),
        );
      },
    );
  }

  Widget _buildBody() {
    if (_controller.isLoading) {
      return const Center(child: CircularProgressIndicator());
    }
    final course = _controller.course;
    if (_controller.errorMessage != null || course == null) {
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
          _buildContextRow(course),
          const SizedBox(height: 12),
          _buildMainCard(course),
          RatingFactorsCard(
            kind: RatingKind.course,
            details: _controller.details,
          ),
          const SizedBox(height: 20),
          _buildInstructorsHeader(course),
          for (final offering in course.offerings)
            _buildInstructorRow(offering),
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
                  'No reviews of ${course.name} yet. Tap '
                  '"Review" below to rate and review anonymously.',
              // which teacher's section the review is about
              chipOf: _controller.teacherNameOf,
            )
          else
            TaggedPostsSection(
              title: 'Student Discussions',
              posts: _controller.posts,
              user: widget.user,
              emptyText:
                  'No posts about ${course.name} yet. Ask the first '
                  'anonymous question below.',
              // every post here is about this course, so only the
              // teacher tag opens another page
              onTeacherTap: (post) =>
                  _openTeacher(post.tag.teacherId!, post.tag.teacherName!),
              onPostTap: _openPost,
            ),
        ],
      ),
    );
  }

  // ---------------- TOP: TYPE CHIP + PROGRAMS ----------------

  // e.g. [Theory & Lab]  BCS / BSE · Semesters 3, 5
  Widget _buildContextRow(CourseGroupModel course) {
    final semesters = _controller.semesters;
    final text = [
      if (course.programs.isNotEmpty) course.programs.join(' / '),
      if (semesters.isNotEmpty)
        '${semesters.length == 1 ? 'Semester' : 'Semesters'} '
            '${semesters.join(', ')}',
    ].join(' · ');

    return Wrap(
      spacing: 8,
      runSpacing: 6,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          decoration: BoxDecoration(
            color: AppColors.primary,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Text(
            course.typeLabel,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: Colors.white,
            ),
          ),
        ),
        if (text.isNotEmpty)
          Text(
            text,
            style: const TextStyle(fontSize: 13, color: AppColors.textMedium),
          ),
      ],
    );
  }

  // ---------------- MAIN CARD ----------------

  Widget _buildMainCard(CourseGroupModel course) {
    final hours = course.estimatedCreditHours;
    final count = course.instructorCount;
    final subtitle = [
      if (hours != null) 'Est. $hours credit hours',
      count == 1 ? 'Taught by 1 teacher' : 'Taught by $count teachers',
    ].join(' · ');

    return Container(
      decoration: AppTheme.cardDecoration(),
      clipBehavior: Clip.antiAlias, // cuts off the corner circle
      child: Stack(
        children: [
          // Faint circle with a book icon in the top-right corner
          Positioned(
            top: -16,
            right: -16,
            child: Container(
              width: 96,
              height: 96,
              alignment: Alignment.center,
              decoration: const BoxDecoration(
                color: AppColors.surfaceContainerLow,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.menu_book_outlined,
                size: 32,
                color: AppColors.surfaceContainerHighest,
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Row(
                  children: [
                    Icon(
                      Icons.school_outlined,
                      size: 15,
                      color: AppColors.accent,
                    ),
                    SizedBox(width: 4),
                    Text(
                      'CUI Sahiwal',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: AppColors.accent,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Padding(
                  // keep the long names clear of the corner circle
                  padding: const EdgeInsets.only(right: 56),
                  child: Text(
                    course.name,
                    style: const TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                      color: AppColors.textDark,
                    ),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  subtitle,
                  style: const TextStyle(
                    fontSize: 13,
                    color: AppColors.textMedium,
                  ),
                ),
                const SizedBox(height: 14),
                // Two boxes side by side, both as tall as the taller one
                IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(
                        child: StatBox(
                          label: 'Peer Verdict',
                          icon: Icons.star_border,
                          value: course.ratingCount == 0
                              ? '–'
                              : course.avgRating.toStringAsFixed(1),
                          valueSuffix: '/ 5.0',
                          caption: ratingsText(course.ratingCount),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: StatBox(
                          label: 'Instructors',
                          icon: Icons.groups_outlined,
                          value: '$count',
                          caption: count == 1 ? 'teacher' : 'teachers',
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                RatingBreakdown(starCounts: _controller.starCounts),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ---------------- INSTRUCTORS ----------------

  Widget _buildInstructorsHeader(CourseGroupModel course) {
    final count = course.offerings.length;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        children: [
          const Expanded(
            child: Text(
              'Assigned Instructors',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: AppColors.textDark,
              ),
            ),
          ),
          Text(
            count == 1 ? '1 section' : '$count sections',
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

  // One teacher of this course: initials, name, Theory/Lab chip, details,
  // their rating for this course and a "Profile" button
  Widget _buildInstructorRow(CourseModel offering) {
    final ratingText = offering.ratingCount == 0
        ? 'No ratings yet'
        : '${offering.avgRating.toStringAsFixed(1)} · '
              '${ratingsText(offering.ratingCount)}';
    final myStars = _controller.myReviewOf(offering.id)?.stars;

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: AppTheme.cardDecoration(),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            alignment: Alignment.center,
            decoration: const BoxDecoration(
              color: AppColors.primaryFixed,
              shape: BoxShape.circle,
            ),
            child: Text(
              TeacherModel.initialsOf(offering.teacherName),
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: AppColors.onPrimaryFixed,
              ),
            ),
          ),
          const SizedBox(width: 12),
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
                      offering.teacherName,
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
                        color: AppColors.surfaceContainerHigh,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        offering.typeLabel,
                        style: const TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textMedium,
                        ),
                      ),
                    ),
                  ],
                ),
                if (offering.details.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    offering.details,
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.textMedium,
                    ),
                  ),
                ],
                const SizedBox(height: 4),
                Row(
                  children: [
                    const Icon(
                      Icons.star,
                      size: 14,
                      color: AppColors.primaryDark,
                    ),
                    const SizedBox(width: 3),
                    Flexible(
                      child: Text(
                        ratingText,
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: AppColors.primaryDark,
                        ),
                      ),
                    ),
                  ],
                ),
                // My own rating of this teacher's section
                if (myStars != null) ...[
                  const SizedBox(height: 2),
                  Text(
                    'You rated $myStars★',
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: AppColors.accent,
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: 8),
          TextButton(
            onPressed: () =>
                _openTeacher(offering.teacherId, offering.teacherName),
            style: TextButton.styleFrom(
              backgroundColor: AppColors.surfaceContainerLow,
              foregroundColor: AppColors.primary,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              minimumSize: const Size(0, 36),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
            child: const Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Profile',
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                ),
                SizedBox(width: 2),
                Icon(Icons.arrow_forward, size: 14),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ---------------- BUTTON ----------------

  Widget _buildAskButton() {
    return ProfileActionBar(
      rateLabel: 'Review',
      onRate: _controller.isSavingRating ? null : _rate,
      onAsk: _askQuestion,
    );
  }
}
