import 'package:flutter/material.dart';
import '../../utils/app_colors.dart';
import '../../utils/validators.dart';

// Dialog for editing a post. It creates and disposes its own text
// controller, so it is safe while the dialog is closing.
class EditPostDialog extends StatefulWidget {
  final String initialText;

  const EditPostDialog({super.key, required this.initialText});

  @override
  State<EditPostDialog> createState() => _EditPostDialogState();
}

class _EditPostDialogState extends State<EditPostDialog> {
  late final TextEditingController _controller;
  String? _errorText;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.initialText);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _save() {
    final text = _controller.text.trim();
    final error = Validators.postContent(text); // same rule as Create Post
    if (error != null) {
      setState(() => _errorText = error);
      return;
    }
    Navigator.pop(context, text); // sends the new text back
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: AppColors.white,
      title: const Text('Edit Post'),
      content: TextField(
        controller: _controller,
        maxLines: 6,
        maxLength: 500,
        autofocus: true,
        decoration: InputDecoration(errorText: _errorText),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        TextButton(
          onPressed: _save,
          child: const Text('Save'),
        ),
      ],
    );
  }
}