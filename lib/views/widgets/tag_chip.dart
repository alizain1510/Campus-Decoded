import 'package:flutter/material.dart';

import '../../utils/app_colors.dart';

// A small capsule showing a teacher or course tag, e.g. "🎓 Dr. Ali Khan".
// onTap opens the profile; onRemove shows an X (used in Create Post).
class TagChip extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback? onTap;
  final VoidCallback? onRemove;

  const TagChip({
    super.key,
    required this.icon,
    required this.label,
    this.onTap,
    this.onRemove,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.tagBackground,
      shape: const StadiumBorder(side: BorderSide(color: AppColors.border)),
      child: InkWell(
        customBorder: const StadiumBorder(),
        onTap: onTap,
        child: Padding(
          padding: EdgeInsets.fromLTRB(10, 5, onRemove == null ? 10 : 4, 5),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 14, color: AppColors.primary),
              const SizedBox(width: 5),
              // Long names are cut with "…" instead of overflowing
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textDark,
                  ),
                ),
              ),
              if (onRemove != null)
                InkWell(
                  customBorder: const CircleBorder(),
                  onTap: onRemove,
                  child: const Padding(
                    padding: EdgeInsets.all(2),
                    child: Icon(
                      Icons.close,
                      size: 16,
                      color: AppColors.outline,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
