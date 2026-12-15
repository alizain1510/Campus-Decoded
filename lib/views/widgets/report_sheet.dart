import 'package:flutter/material.dart';

import '../../controllers/report_controller.dart';
import '../../models/report_model.dart';
import '../../models/user_model.dart';
import '../../utils/app_colors.dart';
import '../../utils/error_text.dart';

// Opens the "Report" sheet for a post, comment or review, sends the report
// and shows the result in a SnackBar. Used by every screen with a Report
// option.
Future<void> reportContent(
  BuildContext context,
  UserModel user,
  ReportTarget target,
) async {
  final reason = await showModalBottomSheet<String>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppColors.white,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
    ),
    builder: (_) => ReportSheet(type: target.type),
  );
  if (reason == null || !context.mounted) return; // closed

  final messenger = ScaffoldMessenger.of(context);
  try {
    await ReportController().report(user, target, reason);
    messenger.showSnackBar(
      const SnackBar(
        content: Text('Thanks. The admin will review your report.'),
      ),
    );
  } catch (e) {
    messenger.showSnackBar(
      SnackBar(content: Text('Could not send the report. ${errorText(e)}')),
    );
  }
}

// Bottom sheet: pick why this post / comment / review is a problem.
// Returns the chosen reason, or null when closed.
class ReportSheet extends StatefulWidget {
  final String type; // 'post', 'comment' or 'review'

  const ReportSheet({super.key, required this.type});

  @override
  State<ReportSheet> createState() => _ReportSheetState();
}

class _ReportSheetState extends State<ReportSheet> {
  String? _reason;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.85,
        ),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Report ${widget.type}',
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: AppColors.textDark,
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    tooltip: 'Close',
                    icon: const Icon(Icons.close),
                  ),
                ],
              ),
              const Text(
                'Why should the admin look at this? The author will not '
                'know who reported it.',
                style: TextStyle(fontSize: 13, color: AppColors.textMedium),
              ),
              const SizedBox(height: 8),
              RadioGroup<String>(
                groupValue: _reason,
                onChanged: (value) => setState(() => _reason = value),
                child: Column(
                  children: [
                    for (final reason in reportReasons)
                      RadioListTile<String>(
                        value: reason,
                        title: Text(reason),
                        contentPadding: EdgeInsets.zero,
                        activeColor: AppColors.primary,
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              ElevatedButton(
                onPressed: _reason == null
                    ? null
                    : () => Navigator.pop(context, _reason),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.error,
                  foregroundColor: Colors.white,
                ),
                child: const Text('Send Report'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
