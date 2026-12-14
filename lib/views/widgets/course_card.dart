import 'package:flutter/material.dart';

import '../../models/course_group_model.dart';
import '../../utils/app_colors.dart';

// One course on Explore (all of its teachers together): name, programs,
// credit hours, type, number of instructors and the average rating.
class CourseCard extends StatelessWidget {
  final CourseGroupModel course;
  final VoidCallback? onTap; // opens the course profile (added later)

  const CourseCard({super.key, required this.course, this.onTap});

  @override
  Widget build(BuildContext context) {
    // e.g. "BCS / BSE • Est. 3 credit hours"
    final details = [
      if (course.programs.isNotEmpty) course.programs.join(' / '),
      if (course.estimatedCreditHours != null)
        'Est. ${course.estimatedCreditHours} credit hours',
    ].join(' • ');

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
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            course.name,
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                              color: AppColors.textDark,
                            ),
                          ),
                          if (details.isNotEmpty) ...[
                            const SizedBox(height: 2),
                            Text(
                              details,
                              style: const TextStyle(
                                fontSize: 13,
                                color: AppColors.textMedium,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    _ratingBox(),
                  ],
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    _chip(course.typeLabel),
                    _chip(
                      course.instructorCount == 1
                          ? '1 instructor'
                          : '${course.instructorCount} instructors',
                    ),
                    Text(
                      course.ratingCount == 1
                          ? '1 rating'
                          : '${course.ratingCount} ratings',
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: AppColors.outline,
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

  // Green box for 4.5 and above, peach below that, grey "New" with no ratings
  Widget _ratingBox() {
    final rating = course.avgRating;
    final Color background;
    final Color foreground;
    if (rating == 0) {
      background = AppColors.surfaceContainerHigh;
      foreground = AppColors.textMedium;
    } else if (rating >= 4.5) {
      background = AppColors.primaryFixed;
      foreground = AppColors.onPrimaryFixed;
    } else {
      background = AppColors.secondaryFixed;
      foreground = AppColors.onSecondaryFixed;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.grade_outlined, size: 15, color: foreground),
          const SizedBox(width: 3),
          Text(
            rating == 0 ? 'New' : rating.toStringAsFixed(1),
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: foreground,
            ),
          ),
        ],
      ),
    );
  }

  Widget _chip(String label) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerHigh,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: const TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w500,
          color: AppColors.textMedium,
        ),
      ),
    );
  }
}
