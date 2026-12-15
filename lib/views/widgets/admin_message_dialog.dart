import 'package:flutter/material.dart';

import '../../utils/app_colors.dart';
import '../../utils/validators.dart';

// Dialog where the admin writes (or edits) the message sent to a student
// with a warning or a removal. Returns the trimmed message, or null when
// cancelled. It owns its TextEditingController and disposes it.
class AdminMessageDialog extends StatefulWidget {
  final String title;
  final String intro; // what will happen, shown above the text field
  final String initialMessage;
  final String confirmLabel; // e.g. "Send Warning"
  final bool isDanger; // red button for removals

  const AdminMessageDialog({
    super.key,
    required this.title,
    required this.intro,
    required this.initialMessage,
    required this.confirmLabel,
    this.isDanger = false,
  });

  @override
  State<AdminMessageDialog> createState() => _AdminMessageDialogState();
}

class _AdminMessageDialogState extends State<AdminMessageDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _messageController = TextEditingController(
    text: widget.initialMessage,
  );

  @override
  void dispose() {
    _messageController.dispose();
    super.dispose();
  }

  void _confirm() {
    if (!_formKey.currentState!.validate()) return;
    Navigator.pop(context, _messageController.text.trim());
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.title),
      content: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                widget.intro,
                style: const TextStyle(
                  fontSize: 13,
                  color: AppColors.textMedium,
                ),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _messageController,
                minLines: 3,
                maxLines: 6,
                maxLength: Validators.maxAdminMessageLength,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(
                  labelText: 'Message to the student',
                  alignLabelWithHint: true,
                ),
                validator: Validators.adminMessage,
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          onPressed: _confirm,
          style: ElevatedButton.styleFrom(
            minimumSize: const Size(0, 40), // not full width (theme)
            backgroundColor: widget.isDanger ? AppColors.error : null,
            foregroundColor: widget.isDanger ? Colors.white : null,
          ),
          child: Text(widget.confirmLabel),
        ),
      ],
    );
  }
}
