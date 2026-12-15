import 'package:flutter/material.dart';

import '../../controllers/post_details_controller.dart';
import '../../models/comment_model.dart';
import '../../models/post_model.dart';
import '../../models/report_model.dart';
import '../../models/user_model.dart';
import '../../utils/app_colors.dart';
import '../../utils/error_text.dart';
import '../../utils/validators.dart';
import '../widgets/comment_tile.dart';
import '../widgets/error_retry.dart';
import '../widgets/page_app_bar.dart';
import '../widgets/post_card.dart';
import '../widgets/vote_bar.dart';
import '../widgets/report_sheet.dart';
import 'course_profile_screen.dart';
import 'teacher_profile_screen.dart';

// Post details (opened by tapping a post): the post, its comments with
// their replies, and a box at the bottom to comment or reply anonymously.
// Data is in PostDetailsController.
class PostDetailsScreen extends StatefulWidget {
  final PostModel post;
  final UserModel user; // the logged-in user

  // Set when opened from a teacher / course profile, so tapping that same
  // tag goes back instead of opening the profile a second time
  final String? fromTeacherId;
  final String? fromCourseName;

  const PostDetailsScreen({
    super.key,
    required this.post,
    required this.user,
    this.fromTeacherId,
    this.fromCourseName,
  });

  @override
  State<PostDetailsScreen> createState() => _PostDetailsScreenState();
}

class _PostDetailsScreenState extends State<PostDetailsScreen> {
  late final PostDetailsController _controller;
  final _textController = TextEditingController();
  final _focusNode = FocusNode(); // to open the keyboard when replying

  @override
  void initState() {
    super.initState();
    _controller = PostDetailsController(post: widget.post, user: widget.user);
    _controller.load();
  }

  @override
  void dispose() {
    _textController.dispose();
    _focusNode.dispose();
    _controller.dispose();
    super.dispose();
  }

  void _showMessage(String text) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  // ---------------- ACTIONS ----------------

  Future<void> _send() async {
    try {
      await _controller.send(_textController.text);
      if (!mounted) return;
      _textController.clear();
      _focusNode.unfocus();
    } catch (e) {
      if (!mounted) return;
      _showMessage(errorText(e));
    }
  }

  void _reply(CommentModel comment) {
    _controller.startReply(comment);
    _focusNode.requestFocus();
  }

  Future<void> _delete(CommentModel comment) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: AppColors.white,
        title: const Text('Delete Comment?'),
        content: const Text(
          'This cannot be undone. Replies to it stay, under '
          '"Comment deleted".',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text(
              'Delete',
              style: TextStyle(color: AppColors.error),
            ),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    try {
      await _controller.deleteComment(comment);
      if (!mounted) return;
      _showMessage('Comment deleted');
    } catch (e) {
      if (!mounted) return;
      _showMessage('Could not delete. ${errorText(e)}');
    }
  }

  // value: VoteSummary.agree or VoteSummary.disagree
  Future<void> _votePost(String value) async {
    try {
      await _controller.votePost(value);
    } catch (e) {
      if (!mounted) return;
      _showMessage('Could not save your vote. ${errorText(e)}');
    }
  }

  Future<void> _voteComment(CommentModel comment, String value) async {
    try {
      await _controller.voteComment(comment, value);
    } catch (e) {
      if (!mounted) return;
      _showMessage('Could not save your vote. ${errorText(e)}');
    }
  }

  void _openTeacher() {
    final tag = widget.post.tag;
    if (tag.teacherId == widget.fromTeacherId) {
      Navigator.pop(context); // back to that teacher's profile
      return;
    }
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => TeacherProfileScreen(
          teacherId: tag.teacherId!,
          teacherName: tag.teacherName!,
          user: widget.user,
        ),
      ),
    );
  }

  void _openCourse() {
    final tag = widget.post.tag;
    if (tag.courseName == widget.fromCourseName) {
      Navigator.pop(context); // back to that course's profile
      return;
    }
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) =>
            CourseProfileScreen(courseName: tag.courseName!, user: widget.user),
      ),
    );
  }

  // ---------------- BUILD ----------------

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: const PageAppBar(title: 'Discussion'),
      body: ListenableBuilder(
        listenable: _controller,
        builder: (context, _) => Column(
          children: [
            Expanded(child: _buildList()),
            _buildComposer(), // stays above the keyboard
          ],
        ),
      ),
    );
  }

  Widget _buildList() {
    return RefreshIndicator(
      onRefresh: _controller.load, // pull down to refresh
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
        physics: const AlwaysScrollableScrollPhysics(),
        children: [
          PostCard(
            post: widget.post,
            isMine: widget.post.userId == widget.user.id,
            onReport: () => reportContent(
              context,
              widget.user,
              ReportTarget.post(widget.post),
            ),
            onTeacherTap: _openTeacher,
            onCourseTap: _openCourse,
            footer: VoteBar(
              votes: _controller.postVotes,
              onVote: _votePost,
              enabled:
                  !_controller.isLoading &&
                  !_controller.isSavingVote(widget.post.id),
            ),
          ),
          const SizedBox(height: 8),
          _buildDiscussionHeader(),
          if (_controller.isLoading)
            const Padding(
              padding: EdgeInsets.all(24),
              child: Center(child: CircularProgressIndicator()),
            )
          else if (_controller.errorMessage != null)
            ErrorRetry(
              message: _controller.errorMessage!,
              onRetry: _controller.retry,
            )
          else if (_controller.comments.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 32),
              child: Text(
                'No comments yet. Start the discussion below.',
                textAlign: TextAlign.center,
                style: TextStyle(color: AppColors.textGrey),
              ),
            )
          else
            for (final thread in _controller.threads) _buildThread(thread),
        ],
      ),
    );
  }

  Widget _buildDiscussionHeader() {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        children: [
          const Text(
            'Student Discussion',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: AppColors.textDark,
            ),
          ),
          const SizedBox(width: 8),
          if (!_controller.isLoading)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(
                color: AppColors.surfaceContainerHigh,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                '${_controller.commentCount}',
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textMedium,
                ),
              ),
            ),
        ],
      ),
    );
  }

  // A comment and, indented below it with a line, its replies
  Widget _buildThread(CommentThread thread) {
    final comment = thread.comment;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (comment == null) _buildDeletedComment() else _buildTile(comment),
        if (thread.replies.isNotEmpty)
          Container(
            margin: const EdgeInsets.only(left: 10, bottom: 8),
            padding: const EdgeInsets.only(left: 12),
            decoration: const BoxDecoration(
              border: Border(
                left: BorderSide(
                  color: AppColors.surfaceContainerHighest,
                  width: 2,
                ),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [for (final reply in thread.replies) _buildTile(reply)],
            ),
          ),
      ],
    );
  }

  Widget _buildTile(CommentModel comment) {
    final mine = _controller.isMine(comment);
    return CommentTile(
      comment: comment,
      isMine: mine,
      isPostAuthor: _controller.isPostAuthor(comment),
      onReply: () => _reply(comment),
      onDelete: mine ? () => _delete(comment) : null,
      onReport: mine
          ? null
          : () => reportContent(
              context,
              widget.user,
              ReportTarget.comment(widget.post.id, comment),
            ),
      votes: _controller.votesOf(comment),
      onVote: (value) => _voteComment(comment, value),
      isSavingVote: _controller.isSavingVote(comment.id),
    );
  }

  Widget _buildDeletedComment() {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerHigh,
        borderRadius: BorderRadius.circular(12),
      ),
      child: const Text(
        'Comment deleted',
        style: TextStyle(
          fontStyle: FontStyle.italic,
          color: AppColors.textGrey,
        ),
      ),
    );
  }

  // ---------------- COMMENT BOX ----------------

  Widget _buildComposer() {
    final replyingTo = _controller.replyingTo;
    return Container(
      decoration: const BoxDecoration(
        color: AppColors.white,
        boxShadow: [
          BoxShadow(
            color: Color(0x0F000000),
            blurRadius: 16,
            offset: Offset(0, -4),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 12, 8),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (replyingTo != null)
                Row(
                  children: [
                    const Icon(Icons.reply, size: 16, color: AppColors.primary),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        'Replying to ${replyingTo.anonymousId}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: AppColors.primary,
                        ),
                      ),
                    ),
                    IconButton(
                      onPressed: _controller.cancelReply,
                      tooltip: 'Cancel reply',
                      icon: const Icon(Icons.close, size: 18),
                      visualDensity: VisualDensity.compact,
                    ),
                  ],
                ),
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Expanded(
                    child: TextField(
                      controller: _textController,
                      focusNode: _focusNode,
                      enabled: !_controller.isSending,
                      minLines: 1,
                      maxLines: 4,
                      maxLength: Validators.maxCommentLength,
                      textCapitalization: TextCapitalization.sentences,
                      decoration: InputDecoration(
                        hintText: replyingTo == null
                            ? 'Comment as ${widget.user.anonymousId}...'
                            : 'Reply anonymously...',
                        counterText: '', // hide the 0/1000 counter
                        isDense: true,
                        filled: true,
                        fillColor: AppColors.surfaceContainerLow,
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 12,
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(24),
                          borderSide: BorderSide.none,
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(24),
                          borderSide: BorderSide.none,
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(24),
                          borderSide: const BorderSide(
                            color: AppColors.primary,
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  SizedBox(
                    width: 44,
                    height: 44,
                    child: IconButton.filled(
                      onPressed: _controller.isSending ? null : _send,
                      tooltip: 'Send',
                      style: IconButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        foregroundColor: Colors.white,
                      ),
                      icon: _controller.isSending
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: AppColors.primary,
                              ),
                            )
                          : const Icon(Icons.send, size: 18),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
