import 'package:flutter/material.dart';
import '../../models/teacher_model.dart';
import '../../utils/app_colors.dart';
import 'rating_badge.dart';

class TeacherCard extends StatelessWidget {
  final TeacherModel teacher;

  const TeacherCard({super.key, required this.teacher});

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
            children: [
              const CircleAvatar(
                radius: 22,
                backgroundColor: AppColors.sage,
                child: Icon(Icons.person, color: AppColors.primary),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  teacher.name,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textDark,
                  ),
                ),
              ),
              RatingBadge(rating: teacher.avgRating),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            'Courses: ${teacher.courseNames}',
            style: const TextStyle(color: AppColors.textGrey, height: 1.4),
          ),
          const SizedBox(height: 6),
          Text(
            '${teacher.courseCount} courses  •  ${teacher.ratingCount} ratings',
            style: const TextStyle(color: AppColors.textGrey, fontSize: 13),
          ),
        ],
      ),
    );
  }
}