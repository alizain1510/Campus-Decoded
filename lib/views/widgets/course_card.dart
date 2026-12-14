import 'package:flutter/material.dart';
import '../../models/course_model.dart';
import '../../utils/app_colors.dart';
import 'rating_badge.dart';

class CourseCard extends StatelessWidget {
  final CourseModel course;

  const CourseCard({super.key, required this.course});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(
                  course.name,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textDark,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              RatingBadge(rating: course.avgRating),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              // Small tag: Lab or Theory
              Container(
                padding:
                const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                decoration: BoxDecoration(
                  color: AppColors.sage,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  course.isLab ? 'Lab' : 'Theory',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppColors.deepGreen,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Text(
                '${course.ratingCount} ratings',
                style: const TextStyle(color: AppColors.textGrey, fontSize: 13),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            'Instructor: ${course.teacherName}',
            style: const TextStyle(color: AppColors.textGrey),
          ),
        ],
      ),
    );
  }
}