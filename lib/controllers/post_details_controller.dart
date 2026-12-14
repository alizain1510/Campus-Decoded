import 'package:flutter/foundation.dart';

import '../models/comment_model.dart';
import '../models/post_model.dart';
import '../models/user_model.dart';
import '../models/vote_model.dart';
import '../repositories/comment_repository.dart';
import '../repositories/vote_repository.dart';
import '../utils/app_exception.dart';
import '../utils/validators.dart';

// Business logic for Post details: loads the comments, puts them into
// threads (comment -> replies), sends comments / replies, deletes my own,
// and saves my Agree / Disagree votes on the post and on comments.
class PostDetailsController extends ChangeNotifier {
  final PostModel post;
  final UserModel user; // the logged-in user

  PostDetailsController({required this.post, required this.user});

  final CommentRepository _repository = CommentRepository.instance;
  final VoteRepository _votes = VoteRepository.instance;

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
      await _loadVotes();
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

  // ---------------- AGREE / DISAGREE ----------------

  VoteSummary postVotes = const VoteSummary();
  Map<String, VoteSummary> _commentVotes = {}; // commentId -> votes

  // Ids of the post / comments whose vote is being saved right now
  final Set<String> _savingVotes = {};

  Future<void> _loadVotes() async {
    postVotes = VoteSummary.fromVotes(
      await _votes.getPostVotes(post.id),
      user.id,
    );
    final byComment = await _votes.getCommentVotes(post.id);
    _commentVotes = {
      for (final entry in byComment.entries)
        entry.key: VoteSummary.fromVotes(entry.value, user.id),
    };
  }

  VoteSummary votesOf(CommentModel comment) {
    return _commentVotes[comment.id] ?? const VoteSummary();
  }

  bool isSavingVote(String id) => _savingVotes.contains(id);

  // value: VoteSummary.agree or VoteSummary.disagree.
  // The counts change straight away; if saving fails they go back
  // and the error is passed on to the screen.
  Future<void> votePost(String value) async {
    if (isSavingVote(post.id)) return; // ignore double taps
    final before = postVotes;
    postVotes = before.tap(value);
    _savingVotes.add(post.id);
    notifyListeners();
    try {
      await _votes.savePostVote(post.id, user.id, postVotes.myVote);
    } catch (e) {
      postVotes = before;
      rethrow;
    } finally {
      _savingVotes.remove(post.id);
      notifyListeners();
    }
  }

  Future<void> voteComment(CommentModel comment, String value) async {
    if (isSavingVote(comment.id)) return;
    final before = votesOf(comment);
    final after = before.tap(value);
    _commentVotes[comment.id] = after;
    _savingVotes.add(comment.id);
    notifyListeners();
    try {
      await _votes.saveCommentVote(post.id, comment.id, user.id, after.myVote);
    } catch (e) {
      _commentVotes[comment.id] = before;
      rethrow;
    } finally {
      _savingVotes.remove(comment.id);
      notifyListeners();
    }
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
