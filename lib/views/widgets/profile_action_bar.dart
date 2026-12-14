import 'package:flutter/material.dart';

import '../../utils/app_colors.dart';

// Buttons pinned at the bottom of the teacher and course profiles:
// "Rate" (or my current stars) and "Ask Anonymously".
class ProfileActionBar extends StatelessWidget {
  final String rateLabel; // e.g. "Rate" or "You: 4★"
  final VoidCallback? onRate; // null while a rating is being saved
  final VoidCallback onAsk;

  const ProfileActionBar({
    super.key,
    required this.rateLabel,
    required this.onRate,
    required this.onAsk,
  });

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
        child: Row(
          children: [
            OutlinedButton.icon(
              onPressed: onRate,
              icon: const Icon(Icons.star_border_rounded, size: 20),
              label: Text(rateLabel),
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.accent,
                side: const BorderSide(color: AppColors.accent),
                minimumSize: const Size(0, 48),
                padding: const EdgeInsets.symmetric(horizontal: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                textStyle: const TextStyle(fontWeight: FontWeight.w600),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: ElevatedButton.icon(
                onPressed: onAsk,
                icon: const Icon(Icons.lock_outline, size: 20),
                label: const Text(
                  'Ask Anonymously',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontWeight: FontWeight.w600),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
