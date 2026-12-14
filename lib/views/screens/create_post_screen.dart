import 'package:flutter/material.dart';

import '../../controllers/create_post_controller.dart';
import '../../models/user_model.dart';
import '../../utils/app_colors.dart';
import '../../utils/validators.dart';
import '../widgets/loading_button.dart';
import '../widgets/page_app_bar.dart';

class CreatePostScreen extends StatefulWidget {
  final UserModel user;
  final VoidCallback onPosted; // called after a post is saved

  const CreatePostScreen({
    super.key,
    required this.user,
    required this.onPosted,
  });

  @override
  State<CreatePostScreen> createState() => _CreatePostScreenState();
}

class _CreatePostScreenState extends State<CreatePostScreen> {
  final _formKey = GlobalKey<FormState>();
  final _contentController = TextEditingController();
  final CreatePostController _controller = CreatePostController();

  @override
  void dispose() {
    _contentController.dispose();
    _controller.dispose();
    super.dispose();
  }

  Future<void> _publish() async {
    if (!_formKey.currentState!.validate()) return;

    try {
      await _controller.publish(widget.user, _contentController.text);

      if (!mounted) return;
      _contentController.clear();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Post published anonymously')),
      );
      // Tells the Home screen to show the feed again
      widget.onPosted();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Could not publish: $e')));
    }
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.sage,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.visibility_off_outlined,
                    color: AppColors.primary,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Posting as ${widget.user.anonymousId}',
                      style: const TextStyle(
                        color: AppColors.deepGreen,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            TextFormField(
              controller: _contentController,
              maxLines: 8,
              maxLength: 500,
              decoration: const InputDecoration(
                hintText: 'Share a review, tip or question...',
              ),
              validator: Validators.postContent,
            ),
            const SizedBox(height: 16),
            // Redraws when the controller's isLoading changes
            ListenableBuilder(
              listenable: _controller,
              builder: (context, _) => LoadingButton(
                label: 'Publish',
                isLoading: _controller.isLoading,
                onPressed: _publish,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// Opens Create Post as its own page (used by the "Ask a Question" buttons on
// the teacher and course profiles). The page closes itself after posting.
void openAskPage(BuildContext context, UserModel user, String about) {
  Navigator.push(
    context,
    MaterialPageRoute(
      builder: (pageContext) => Scaffold(
        appBar: PageAppBar(title: 'Ask about $about'),
        body: CreatePostScreen(
          user: user,
          onPosted: () => Navigator.pop(pageContext),
        ),
      ),
    ),
  );
}
