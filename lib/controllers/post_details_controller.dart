import 'package:flutter/foundation.dart';

import '../models/comment_model.dart';
import '../models/post_model.dart';
import '../models/user_model.dart';
import '../repositories/comment_repository.dart';
import '../utils/app_exception.dart';
import '../utils/validators.dart';

// Business logic for Post details: loads the comments, puts them into
// threads (comment -> replies), sends comments / replies, deletes my own.
class PostDetailsController extends ChangeNotifier {
  final PostModel post;
  final UserModel user; // the logged-in user

  PostDetailsController({required this.post, required this.user});

  final CommentRepository _repository = CommentRepository.instance;

  List<CommentModel> comments = []; // flat list, oldest first
  bool isLoading = true;
  bool isSending = false;
  String? errorMessage;

  // The comment being replied to (null = writing a new comment)
  CommentModel? replyingTo;

  Future<void> load() async {
    errorMessage = null;
    try {
      comments = await _repository.getComments(post.id);
    } catch (e) {
      errorMessage = 'Could not load the comments.';
      debugPrint('Comments load failed: $e');
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  Future<void> retry() async {
    isLoading = true;
    notifyListeners();
    await load();
  }

  List<CommentThread> get threads => CommentThread.build(comments);

  int get commentCount => comments.length;

  bool isMine(CommentModel comment) => comment.userId == user.id;

  // The post's writer commenting on their own post ("OP" badge)
  bool isPostAuthor(CommentModel comment) => comment.userId == post.userId;

  // ---------------- REPLYING ----------------

  void startReply(CommentModel comment) {
    replyingTo = comment;
    notifyListeners();
  }

  void cancelReply() {
    replyingTo = null;
    notifyListeners();
  }

  // Only 2 levels: a reply to a reply goes under the same top-level
  // comment, with "@anonymousId" at the start of the text.
  String _finalText(String text) {
    final target = replyingTo;
    if (target != null && target.isReply) {
      return '@${target.anonymousId} $text';
    }
    return text;
  }

  // ---------------- SEND & DELETE ----------------

  // Saves the comment (or reply) and reloads the list.
  // Throws AppException if the text is not valid.
  Future<void> send(String text) async {
    final content = _finalText(text.trim());
    final error = Validators.commentContent(content);
    if (error != null) throw AppException(error);

    final target = replyingTo;
    isSending = true;
    notifyListeners();
    try {
      await _repository.addComment(
        postId: post.id,
        user: user,
        content: content,
        // a reply always points to the top-level comment
        parentId: target == null ? null : (target.parentId ?? target.id),
      );
      replyingTo = null;
      comments = await _repository.getComments(post.id);
    } finally {
      isSending = false;
      notifyListeners();
    }
  }

  Future<void> deleteComment(CommentModel comment) async {
    if (!isMine(comment)) {
      throw AppException('You can only delete your own comments');
    }
    await _repository.deleteComment(post.id, comment.id);
    if (replyingTo?.id == comment.id) replyingTo = null;
    comments = await _repository.getComments(post.id);
    notifyListeners();
  }
}
