import 'package:flutter/material.dart';

import '../../models/teacher_model.dart';
import '../../utils/app_colors.dart';
import 'rating_badge.dart';

// One teacher row on Explore: initials avatar, name, courses and rating
class TeacherCard extends StatelessWidget {
  final TeacherModel teacher;
  final VoidCallback? onTap; // opens the profile (added with the profile page)

  const TeacherCard({super.key, required this.teacher, this.onTap});

  @override
  Widget build(BuildContext context) {
    // Avatars alternate between light green and light peach
    final isGreen = teacher.name.codeUnits.fold(0, (a, b) => a + b).isEven;

    // One course: show its name. More: show how many.
    final subtitle = teacher.courseCount == 1
        ? teacher.courseNames.first
        : '${teacher.courseCount} courses';

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0A202923),
            blurRadius: 3,
            offset: Offset(0, 1),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: isGreen
                        ? AppColors.primaryFixed
                        : AppColors.secondaryFixed,
                    shape: BoxShape.circle,
                  ),
                  child: Text(
                    teacher.initials,
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: isGreen
                          ? AppColors.onPrimaryFixed
                          : AppColors.onSecondaryFixed,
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
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textDark,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        subtitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 13,
                          color: AppColors.textMedium,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    RatingBadge(rating: teacher.avgRating),
                    const SizedBox(height: 4),
                    Text(
                      teacher.ratingCount == 1
                          ? '1 rating'
                          : '${teacher.ratingCount} ratings',
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w500,
                        color: AppColors.primaryDark,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
