import 'package:flutter/material.dart';

import '../../models/post_model.dart';
import '../../models/report_model.dart';
import '../../models/user_model.dart';
import '../../utils/app_colors.dart';
import '../../utils/app_theme.dart';
import 'post_card.dart';
import 'report_sheet.dart';

// "Posts about ..." on the teacher and course profiles: a heading with the
// number of posts, then the posts (or a message when there are none).
// Editing / deleting stays on the Home feed, so no menu is shown here.
class TaggedPostsSection extends StatelessWidget {
  final String title;
  final List<PostModel> posts;
  final UserModel user; // to mark the user's own posts with "You"
  final String emptyText;
  final void Function(PostModel post)? onTeacherTap;
  final void Function(PostModel post)? onCourseTap;
  final void Function(PostModel post) onPostTap; // opens the post's details

  const TaggedPostsSection({
    super.key,
    required this.title,
    required this.posts,
    required this.user,
    required this.emptyText,
    this.onTeacherTap,
    this.onCourseTap,
    required this.onPostTap,
  });

  @override
  Widget build(BuildContext context) {
    final count = posts.length;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textDark,
                  ),
                ),
              ),
              Text(
                count == 1 ? '1 post' : '$count posts',
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: AppColors.primaryDark,
                ),
              ),
            ],
          ),
        ),
        if (posts.isEmpty)
          Container(
            padding: const EdgeInsets.all(16),
            decoration: AppTheme.cardDecoration(),
            child: Row(
              children: [
                const Icon(
                  Icons.forum_outlined,
                  color: AppColors.outline,
                  size: 22,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    emptyText,
                    style: const TextStyle(
                      fontSize: 13,
                      color: AppColors.textMedium,
                    ),
                  ),
                ),
              ],
            ),
          )
        else
          for (final post in posts)
            PostCard(
              post: post,
              isMine: post.userId == user.id,
              onReport: () =>
                  reportContent(context, user, ReportTarget.post(post)),
              onTap: () => onPostTap(post),
              onTeacherTap: onTeacherTap == null
                  ? null
                  : () => onTeacherTap!(post),
              onCourseTap: onCourseTap == null
                  ? null
                  : () => onCourseTap!(post),
            ),
      ],
    );
  }
}
