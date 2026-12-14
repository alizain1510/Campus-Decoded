import 'package:flutter/material.dart';

import '../../controllers/create_post_controller.dart';
import '../../models/post_tag_model.dart';
import '../../models/user_model.dart';
import '../../utils/app_colors.dart';
import '../../utils/error_text.dart';
import '../../utils/validators.dart';
import '../widgets/loading_button.dart';
import '../widgets/page_app_bar.dart';
import '../widgets/tag_chip.dart';
import '../widgets/tag_picker_sheet.dart';

class CreatePostScreen extends StatefulWidget {
  final UserModel user;
  final VoidCallback onPosted; // called after a post is saved

  // Teacher / course already tagged (from the "Ask a Question" buttons)
  final PostTagModel initialTag;

  const CreatePostScreen({
    super.key,
    required this.user,
    required this.onPosted,
    this.initialTag = const PostTagModel(),
  });

  @override
  State<CreatePostScreen> createState() => _CreatePostScreenState();
}

class _CreatePostScreenState extends State<CreatePostScreen> {
  final _formKey = GlobalKey<FormState>();
  final _contentController = TextEditingController();
  late final CreatePostController _controller;

  @override
  void initState() {
    super.initState();
    _controller = CreatePostController(initialTag: widget.initialTag);
  }

  @override
  void dispose() {
    _contentController.dispose();
    _controller.dispose();
    super.dispose();
  }

  void _showMessage(String text) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  Future<void> _publish() async {
    if (!_formKey.currentState!.validate()) return;

    try {
      await _controller.publish(widget.user, _contentController.text);

      if (!mounted) return;
      _contentController.clear();
      _showMessage('Post published anonymously');
      // Tells the Home screen (or the Ask page) that the post is saved
      widget.onPosted();
    } catch (e) {
      if (!mounted) return;
      _showMessage('Could not publish. ${errorText(e)}');
    }
  }

  // ---------------- TAG PICKERS ----------------

  // Reads the teachers and courses the first time a picker opens.
  // Returns false (and shows a message) if they could not be loaded.
  Future<bool> _loadOptions() async {
    FocusScope.of(context).unfocus(); // hide the keyboard
    try {
      await _controller.loadTagOptions();
      return true;
    } catch (e) {
      if (mounted) _showMessage('Could not load teachers and courses: $e');
      return false;
    }
  }

  // Shows a TagPickerSheet and returns the picked id (null if closed)
  Future<String?> _showPicker(
    String title,
    String hint,
    List<TagPickerItem> items,
  ) {
    return showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true, // lets the sheet be taller than half
      backgroundColor: AppColors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (_) =>
          TagPickerSheet(title: title, searchHint: hint, items: items),
    );
  }

  Future<void> _pickTeacher() async {
    if (!await _loadOptions() || !mounted) return;
    final teachers = _controller.teacherOptions;
    final id = await _showPicker('Tag a Teacher', 'Search teachers', [
      for (final teacher in teachers)
        TagPickerItem(
          id: teacher.id,
          title: teacher.name,
          subtitle: teacher.courseNames.join(', '),
        ),
    ]);
    if (id == null) return;
    _controller.selectTeacher(teachers.firstWhere((t) => t.id == id));
  }

  Future<void> _pickCourse() async {
    if (!await _loadOptions() || !mounted) return;
    final name = await _showPicker('Tag a Course', 'Search courses', [
      for (final course in _controller.courseOptions)
        TagPickerItem(id: course, title: course),
    ]);
    if (name == null) return;
    _controller.selectCourse(name);
  }

  // ---------------- BUILD ----------------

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
            // Redraws when the tag or isLoading changes
            ListenableBuilder(
              listenable: _controller,
              builder: (context, _) => _buildTagSection(),
            ),
            const SizedBox(height: 16),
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

  // "Tag Teacher or Course" with the picked tags, or "+ Add" buttons
  Widget _buildTagSection() {
    final tag = _controller.tag;
    final busy = _controller.isLoadingOptions || _controller.isLoading;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Expanded(
              child: Text(
                'Tag Teacher or Course',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textDark,
                ),
              ),
            ),
            if (_controller.isLoadingOptions)
              const SizedBox(
                width: 16,
                height: 16,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            else
              const Text(
                'Optional',
                style: TextStyle(fontSize: 12, color: AppColors.textGrey),
              ),
          ],
        ),
        const SizedBox(height: 4),
        const Text(
          'Tagged posts also show on that teacher’s or course’s page.',
          style: TextStyle(fontSize: 12, color: AppColors.textGrey),
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            if (tag.hasTeacher)
              TagChip(
                icon: Icons.badge_outlined,
                label: tag.teacherName!,
                onRemove: busy ? null : _controller.removeTeacher,
              )
            else
              _buildAddButton('Add Teacher', busy ? null : _pickTeacher),
            if (tag.hasCourse)
              TagChip(
                icon: Icons.menu_book_outlined,
                label: tag.courseName!,
                onRemove: busy ? null : _controller.removeCourse,
              )
            else
              _buildAddButton('Add Course', busy ? null : _pickCourse),
          ],
        ),
      ],
    );
  }

  Widget _buildAddButton(String label, VoidCallback? onPressed) {
    return OutlinedButton.icon(
      onPressed: onPressed,
      icon: const Icon(Icons.add, size: 16),
      label: Text(label),
      style: OutlinedButton.styleFrom(
        foregroundColor: AppColors.primary,
        side: const BorderSide(color: AppColors.border),
        shape: const StadiumBorder(),
        minimumSize: const Size(0, 34),
        padding: const EdgeInsets.symmetric(horizontal: 12),
        textStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
      ),
    );
  }
}

// Opens Create Post as its own page, with the teacher / course already
// tagged (used by the "Ask a Question" buttons on the profiles).
// The page closes itself after posting, then onPosted runs.
void openAskPage(
  BuildContext context,
  UserModel user,
  PostTagModel tag, {
  VoidCallback? onPosted,
}) {
  Navigator.push(
    context,
    MaterialPageRoute(
      builder: (pageContext) => Scaffold(
        appBar: PageAppBar(title: 'Ask about ${tag.label}'),
        body: CreatePostScreen(
          user: user,
          initialTag: tag,
          onPosted: () {
            Navigator.pop(pageContext);
            onPosted?.call();
          },
        ),
      ),
    ),
  );
}
