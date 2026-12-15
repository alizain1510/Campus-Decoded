import 'package:flutter/material.dart';

import '../../models/post_model.dart';
import '../../utils/app_colors.dart';
import '../../utils/time_utils.dart';
import 'tag_chip.dart';

// One post (home feed, teacher / course profiles). Shows ONLY the anonymous ID.
// If the post belongs to the logged-in user and onEdit / onDelete are given,
// a menu with Edit / Delete appears. On other people's posts the menu
// has Report instead (when onReport is given).
// Teacher / course tags appear under the text; tapping one opens its profile.
class PostCard extends StatelessWidget {
  final PostModel post;
  final bool isMine;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;
  final VoidCallback? onReport; // other people's posts only
  final VoidCallback? onTeacherTap;
  final VoidCallback? onCourseTap;
  final VoidCallback? onTap; // opens the post's details
  final Widget? footer; // shown under the post, e.g. the vote buttons

  const PostCard({
    super.key,
    required this.post,
    this.isMine = false,
    this.onEdit,
    this.onDelete,
    this.onReport,
    this.onTeacherTap,
    this.onCourseTap,
    this.onTap,
    this.footer,
  });

  // Each post gets one of three avatar colors (based on its id)
  Color _avatarColor() {
    const colors = [
      Color(0xFFE6F1E7), // light green
      Color(0xFFFFDBCF), // light orange
      Color(0xFFDBE5DC), // grey green
    ];
    return colors[post.id.hashCode.abs() % colors.length];
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: const [
          BoxShadow(
            color: Color(0x14000000), // very soft shadow
            blurRadius: 4,
            offset: Offset(0, 1),
          ),
        ],
      ),
      // Material + InkWell: the ripple when the post is tapped
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 8, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Top row: avatar, anonymous ID, dot, time, pill, menu
                Row(
                  children: [
                    CircleAvatar(
                      radius: 14,
                      backgroundColor: _avatarColor(),
                      child: const Icon(
                        Icons.person,
                        size: 16,
                        color: AppColors.primary,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        post.anonymousId,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 13,
                          color: AppColors.textDark,
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Container(
                      width: 4,
                      height: 4,
                      decoration: const BoxDecoration(
                        color: Color(0xFFC0C9C3),
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      timeAgo(DateTime.parse(post.createdAt)),
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.textGrey,
                      ),
                    ),
                    const Spacer(),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.surfaceContainer,
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.visibility_off_outlined,
                            size: 12,
                            color: AppColors.primary,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            isMine ? 'You' : 'Anonymous',
                            style: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: AppColors.primary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    // Edit / Delete menu: ONLY for my own posts
                    if (isMine && (onEdit != null || onDelete != null))
                      PopupMenuButton<String>(
                        icon: const Icon(
                          Icons.more_horiz,
                          size: 20,
                          color: AppColors.textGrey,
                        ),
                        padding: EdgeInsets.zero,
                        onSelected: (value) {
                          if (value == 'edit') onEdit?.call();
                          if (value == 'delete') onDelete?.call();
                        },
                        itemBuilder: (context) => const [
                          PopupMenuItem(
                            value: 'edit',
                            child: Row(
                              children: [
                                Icon(
                                  Icons.edit_outlined,
                                  size: 18,
                                  color: AppColors.primary,
                                ),
                                SizedBox(width: 10),
                                Text('Edit'),
                              ],
                            ),
                          ),
                          PopupMenuItem(
                            value: 'delete',
                            child: Row(
                              children: [
                                Icon(
                                  Icons.delete_outline,
                                  size: 18,
                                  color: AppColors.error,
                                ),
                                SizedBox(width: 10),
                                Text(
                                  'Delete',
                                  style: TextStyle(color: AppColors.error),
                                ),
                              ],
                            ),
                          ),
                        ],
                      )
                    else if (!isMine && onReport != null)
                      PopupMenuButton<String>(
                        tooltip: 'More',
                        icon: const Icon(
                          Icons.more_horiz,
                          size: 20,
                          color: AppColors.textGrey,
                        ),
                        padding: EdgeInsets.zero,
                        onSelected: (_) => onReport?.call(),
                        itemBuilder: (context) => const [
                          PopupMenuItem(
                            value: 'report',
                            child: Row(
                              children: [
                                Icon(
                                  Icons.flag_outlined,
                                  size: 18,
                                  color: AppColors.error,
                                ),
                                SizedBox(width: 10),
                                Text('Report'),
                              ],
                            ),
                          ),
                        ],
                      )
                    else
                      const SizedBox(width: 8),
                  ],
                ),
                const SizedBox(height: 12),
                // Post text
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: Text(
                    post.content,
                    style: const TextStyle(
                      fontSize: 15,
                      height: 1.5,
                      color: AppColors.textDark,
                    ),
                  ),
                ),
                // Teacher / course tags (old posts have none)
                if (!post.tag.isEmpty) ...[
                  const SizedBox(height: 10),
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        if (post.tag.hasTeacher)
                          TagChip(
                            icon: Icons.badge_outlined,
                            label: post.tag.teacherName!,
                            onTap: onTeacherTap,
                          ),
                        if (post.tag.hasCourse)
                          TagChip(
                            icon: Icons.menu_book_outlined,
                            label: post.tag.courseName!,
                            onTap: onCourseTap,
                          ),
                      ],
                    ),
                  ),
                ],
                // Extra row at the bottom (Agree / Disagree on Post details)
                if (footer != null) ...[const SizedBox(height: 12), footer!],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
