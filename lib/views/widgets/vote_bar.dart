import 'package:flutter/material.dart';

import '../../models/vote_model.dart';
import '../../utils/app_colors.dart';

// Agree / Disagree buttons with their counts; my vote is highlighted.
// Big version (post): "✓ Agree 25" "✕ Disagree 3" inside a light pill.
// Small version (comments): "↑ 18" "↓ 0", so it fits next to Reply.
class VoteBar extends StatelessWidget {
  final VoteSummary votes;
  final void Function(String value) onVote; // VoteSummary.agree / .disagree
  final bool small;
  final bool enabled; // false while the vote is being saved

  const VoteBar({
    super.key,
    required this.votes,
    required this.onVote,
    this.small = false,
    this.enabled = true,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: small ? Colors.transparent : AppColors.surfaceContainerLow,
        borderRadius: BorderRadius.circular(20),
      ),
      // Wrap: the two buttons go on two lines if they do not fit
      child: Wrap(
        spacing: 4,
        runSpacing: 4,
        children: [
          _button(
            value: VoteSummary.agree,
            icon: small ? Icons.arrow_upward : Icons.check_circle_outline,
            text: small ? '${votes.agreeCount}' : 'Agree ${votes.agreeCount}',
            activeBackground: AppColors.primary,
            activeText: Colors.white,
          ),
          _button(
            value: VoteSummary.disagree,
            icon: small ? Icons.arrow_downward : Icons.cancel_outlined,
            text: small
                ? '${votes.disagreeCount}'
                : 'Disagree ${votes.disagreeCount}',
            activeBackground: AppColors.secondaryFixed,
            activeText: AppColors.onSecondaryFixed,
          ),
        ],
      ),
    );
  }

  Widget _button({
    required String value,
    required IconData icon,
    required String text,
    required Color activeBackground,
    required Color activeText,
  }) {
    final isActive = votes.myVote == value;
    final color = isActive ? activeText : AppColors.textMedium;
    final count = value == VoteSummary.agree
        ? votes.agreeCount
        : votes.disagreeCount;
    final label = value == VoteSummary.agree ? 'Agree' : 'Disagree';

    // Screen readers say e.g. "Agree, 18 votes, selected"
    return Semantics(
      button: true,
      selected: isActive,
      label: '$label, $count ${count == 1 ? 'vote' : 'votes'}',
      excludeSemantics: true,
      child: Material(
        color: isActive ? activeBackground : Colors.transparent,
        shape: const StadiumBorder(),
        child: InkWell(
          customBorder: const StadiumBorder(),
          onTap: enabled ? () => onVote(value) : null,
          child: Padding(
            padding: EdgeInsets.symmetric(
              horizontal: small ? 8 : 12,
              vertical: small ? 5 : 7,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, size: small ? 15 : 17, color: color),
                const SizedBox(width: 4),
                Text(
                  text,
                  style: TextStyle(
                    fontSize: small ? 12 : 13,
                    fontWeight: isActive ? FontWeight.w700 : FontWeight.w500,
                    color: color,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
