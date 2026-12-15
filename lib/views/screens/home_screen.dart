import 'dart:async';

import 'package:flutter/material.dart';

import '../../controllers/home_controller.dart';
import '../../models/post_model.dart';
import '../../models/report_model.dart';
import '../../models/user_model.dart';
import '../../utils/app_colors.dart';
import '../../utils/error_text.dart';
import '../widgets/edit_post_dialog.dart';
import '../widgets/feed_actions.dart';
import '../widgets/post_card.dart';
import '../widgets/report_sheet.dart';
import 'activity_screen.dart';
import 'course_profile_screen.dart';
import 'create_post_screen.dart';
import 'explore_screen.dart';
import 'post_details_screen.dart';
import 'profile_screen.dart';
import 'teacher_profile_screen.dart';

// The main screen after login: header, the 5-tab bottom bar and the feed.
// The feed's data and rules are in HomeController.
class HomeScreen extends StatefulWidget {
  final UserModel user; // the logged-in user (sent from Login / Splash)

  const HomeScreen({super.key, required this.user});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  late final HomeController _controller;
  StreamSubscription<String>? _notificationSubscription;
  int _currentIndex = 0; // 0 Home, 1 Explore, 2 Post, 3 Activity, 4 Profile
  int _unreadNotices = 0; // badge on the Activity tab

  // Icons for the filter chips (names are in HomeController.filters)
  final List<IconData> _filterIcons = [
    Icons.auto_awesome,
    Icons.history,
    Icons.person_outline,
  ];

  @override
  void initState() {
    super.initState();
    _controller = HomeController(widget.user);
    _setup();
  }

  @override
  void dispose() {
    _notificationSubscription?.cancel();
    _controller.dispose();
    super.dispose();
  }

  Future<void> _setup() async {
    try {
      await _controller.setup(); // sample data + posts
      await _loadVotesAndCounts();
    } catch (e) {
      _showMessage('Could not load posts. ${errorText(e)}');
    }

    await _loadUnreadNotices();

    // Push notifications: shown as a SnackBar while the app is open
    _notificationSubscription = _controller.notificationTexts.listen(
      _showMessage,
    );
    try {
      await _controller.setupNotifications();
    } catch (e) {
      debugPrint('Notifications not set up: $e'); // the feed still works
    }
  }

  // Number on the Activity tab (messages from the admin)
  Future<void> _loadUnreadNotices() async {
    try {
      final count = await _controller.getUnreadNoticeCount();
      if (!mounted) return;
      setState(() => _unreadNotices = count);
    } catch (e) {
      debugPrint('Unread notices not loaded: $e'); // the badge is optional
    }
  }

  void _showMessage(String text) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  // Reloads the feed (pull to refresh, coming back to the Home tab)
  Future<void> _refresh() async {
    try {
      await _controller.loadPosts();
    } catch (e) {
      _showMessage('Could not load posts. ${errorText(e)}');
      return;
    }
    await _loadVotesAndCounts();
  }

  // Agree / Disagree counts and comment counts under each post
  Future<void> _loadVotesAndCounts() async {
    try {
      await _controller.loadVotesAndCounts();
    } catch (e) {
      _showMessage('Could not load votes. ${errorText(e)}');
    }
  }

  // value: VoteSummary.agree or VoteSummary.disagree
  Future<void> _vote(PostModel post, String value) async {
    try {
      await _controller.votePost(post, value);
    } catch (e) {
      _showMessage('Could not save your vote. ${errorText(e)}');
    }
  }

  // ---------------- EDIT & DELETE ----------------

  // Opens a dialog with the old text, saves the new text
  Future<void> _editPost(PostModel post) async {
    final newText = await showDialog<String>(
      context: context,
      builder: (dialogContext) => EditPostDialog(initialText: post.content),
    );

    // null means the user pressed Cancel
    if (newText == null || newText == post.content) return;

    try {
      await _controller.updatePost(post, newText);
      _showMessage('Post updated');
    } catch (e) {
      _showMessage(errorText(e));
    }
  }

  // Asks for confirmation, then deletes the post
  Future<void> _deletePost(PostModel post) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: AppColors.white,
          title: const Text('Delete Post?'),
          content: const Text('This cannot be undone.'),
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
        );
      },
    );

    if (confirmed != true) return;

    try {
      await _controller.deletePost(post);
      _showMessage('Post deleted');
    } catch (e) {
      _showMessage(errorText(e));
    }
  }

  // ---------------- OPEN A POST / TAG ----------------

  // A post was tapped: open its details and comments
  // (votes or comments may change there, so the counts are reloaded after)
  Future<void> _openPost(PostModel post) async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => PostDetailsScreen(post: post, user: widget.user),
      ),
    );
    await _loadVotesAndCounts();
  }

  // A teacher tag on a post was tapped: open that teacher's profile
  Future<void> _openTeacher(PostModel post) async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => TeacherProfileScreen(
          teacherId: post.tag.teacherId!,
          teacherName: post.tag.teacherName!,
          user: widget.user,
        ),
      ),
    );
    _refresh(); // a question may have been posted from the profile
  }

  // A course tag on a post was tapped: open that course's profile
  Future<void> _openCourse(PostModel post) async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => CourseProfileScreen(
          courseName: post.tag.courseName!,
          user: widget.user,
        ),
      ),
    );
    _refresh();
  }

  // ---------------- HEADER ----------------

  PreferredSizeWidget _buildHeader() {
    return AppBar(
      automaticallyImplyLeading: false,
      backgroundColor: AppColors.background,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      toolbarHeight: 64,
      titleSpacing: 20,
      title: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: Image.asset('assets/images/logo.png', width: 34, height: 34),
          ),
          const SizedBox(width: 10),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Row(
                children: [
                  const Text(
                    'Campus Decoded',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: AppColors.primaryDark,
                    ),
                  ),
                  const SizedBox(width: 4),
                  Container(
                    width: 6,
                    height: 6,
                    decoration: const BoxDecoration(
                      color: AppColors.secondary,
                      shape: BoxShape.circle,
                    ),
                  ),
                ],
              ),
              const Text(
                'CUI SAHIWAL',
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 1,
                  color: AppColors.textGrey,
                ),
              ),
            ],
          ),
        ],
      ),
      actions: [
        // Small green avatar, opens the Profile tab
        GestureDetector(
          onTap: () => setState(() => _currentIndex = 4),
          child: Container(
            margin: const EdgeInsets.only(right: 20),
            width: 32,
            height: 32,
            decoration: const BoxDecoration(
              color: AppColors.primary,
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.person, size: 18, color: Colors.white),
          ),
        ),
      ],
    );
  }

  // ---------------- HOME FEED ----------------

  Widget _buildFilterChips() {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          for (int i = 0; i < HomeController.filters.length; i++)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: GestureDetector(
                onTap: () => _controller.selectFilter(i),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 7,
                  ),
                  decoration: BoxDecoration(
                    color: _controller.filterIndex == i
                        ? AppColors.primary
                        : AppColors.white,
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0x14000000),
                        blurRadius: 3,
                        offset: Offset(0, 1),
                      ),
                    ],
                  ),
                  child: Row(
                    children: [
                      Icon(
                        _filterIcons[i],
                        size: 15,
                        color: _controller.filterIndex == i
                            ? Colors.white
                            : AppColors.textGrey,
                      ),
                      const SizedBox(width: 5),
                      Text(
                        HomeController.filters[i],
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: _controller.filterIndex == i
                              ? Colors.white
                              : AppColors.textDark,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  // Green tip card shown after the first post
  Widget _buildBriefCard() {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [AppColors.primary, AppColors.primaryDark],
        ),
        borderRadius: BorderRadius.circular(12),
      ),
      child: const Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.lightbulb_outline, color: Color(0xFFB8EED8), size: 24),
          SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'CAMPUS DECODED BRIEF',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1,
                    color: Color(0xFFB8EED8),
                  ),
                ),
                SizedBox(height: 4),
                Text(
                  'Share honest reviews. Your name and email are never shown, only your anonymous ID.',
                  style: TextStyle(
                    fontSize: 13,
                    height: 1.4,
                    color: Color(0xFFECF6ED),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // Shown at the bottom of the feed
  Widget _buildEndOfFeed() {
    return Padding(
      padding: const EdgeInsets.only(top: 16, bottom: 8),
      child: Column(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: const BoxDecoration(
              color: AppColors.surfaceContainer,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.local_cafe_outlined,
              size: 20,
              color: AppColors.primary,
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            "You're completely caught up",
            style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
          ),
          const SizedBox(height: 4),
          const Text(
            'Have a question about a teacher or course?\nShare it anonymously.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 13, color: AppColors.textGrey),
          ),
          const SizedBox(height: 12),
          ElevatedButton.icon(
            onPressed: () => setState(() => _currentIndex = 2),
            icon: const Icon(Icons.add_circle_outline, size: 16),
            label: const Text('Write a Post'),
            style: ElevatedButton.styleFrom(minimumSize: const Size(160, 40)),
          ),
        ],
      ),
    );
  }

  Widget _buildFeed() {
    if (_controller.isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    final posts = _controller.filteredPosts;

    return RefreshIndicator(
      onRefresh: _refresh, // pull down to refresh
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
        children: [
          // Small heading row
          Row(
            children: [
              const Text(
                'Your campus, decoded.',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: AppColors.primary,
                ),
              ),
              const SizedBox(width: 8),
              Container(
                width: 4,
                height: 4,
                decoration: const BoxDecoration(
                  color: AppColors.secondary,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 8),
              const Text(
                'Live Feed',
                style: TextStyle(fontSize: 11, color: AppColors.textGrey),
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFFE1EBE1),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.school_outlined,
                      size: 13,
                      color: AppColors.primary,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      '${_controller.posts.length} posts',
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          _buildFilterChips(),
          const SizedBox(height: 12),

          if (posts.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 40),
              child: Center(
                child: Text(
                  'No posts here yet.',
                  style: TextStyle(color: AppColors.textGrey),
                ),
              ),
            )
          else
            for (int i = 0; i < posts.length; i++) ...[
              PostCard(
                post: posts[i],
                // Edit / Delete only appear on posts written by this user
                isMine: _controller.isMine(posts[i]),
                onEdit: () => _editPost(posts[i]),
                onDelete: () => _deletePost(posts[i]),
                onReport: () => reportContent(
                  context,
                  widget.user,
                  ReportTarget.post(posts[i]),
                ),
                onTeacherTap: () => _openTeacher(posts[i]),
                onCourseTap: () => _openCourse(posts[i]),
                onTap: () => _openPost(posts[i]),
                footer: _buildFeedActions(posts[i]),
              ),
              // tip card after the first post (only on "For You")
              if (i == 0 && _controller.filterIndex == 0) _buildBriefCard(),
            ],

          _buildEndOfFeed(),
        ],
      ),
    );
  }

  // Agree / Disagree and the comment chip under a post
  // (null until the votes are loaded, so no wrong zeros are shown)
  Widget? _buildFeedActions(PostModel post) {
    final votes = _controller.votesOf(post);
    if (votes == null) return null;
    return FeedActions(
      votes: votes,
      onVote: (value) => _vote(post, value),
      enabled: !_controller.isSavingVote(post),
      commentCount: _controller.commentCountOf(post),
      onComments: () => _openPost(post),
    );
  }

  // ---------------- BOTTOM BAR ----------------

  Widget _navItem(IconData icon, String label, int index, {int badge = 0}) {
    final selected = _currentIndex == index;
    final color = selected ? AppColors.primary : AppColors.textGrey;

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () {
        setState(() => _currentIndex = index);
        if (index == 0) _refresh(); // refresh feed when coming back
      },
      child: SizedBox(
        width: 64,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // red number, e.g. unread admin messages
            Badge(
              isLabelVisible: badge > 0,
              label: Text('$badge'),
              backgroundColor: AppColors.error,
              child: Icon(icon, size: 24, color: color),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: TextStyle(
                fontSize: 11,
                fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBottomBar() {
    return Container(
      decoration: const BoxDecoration(
        color: AppColors.background,
        boxShadow: [
          BoxShadow(
            color: Color(0x0D000000),
            blurRadius: 12,
            offset: Offset(0, -2),
          ),
        ],
      ),
      child: SafeArea(
        child: SizedBox(
          height: 64,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _navItem(Icons.newspaper, 'Home', 0),
              _navItem(Icons.explore_outlined, 'Explore', 1),
              // Round green + button in the middle
              GestureDetector(
                onTap: () => setState(() => _currentIndex = 2),
                child: Container(
                  width: 46,
                  height: 46,
                  decoration: const BoxDecoration(
                    color: AppColors.primary,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.add, color: Colors.white, size: 26),
                ),
              ),
              _navItem(
                Icons.notifications_outlined,
                'Activity',
                3,
                badge: _unreadNotices,
              ),
              _navItem(Icons.shield_outlined, 'Profile', 4),
            ],
          ),
        ),
      ),
    );
  }

  // ---------------- BUILD ----------------

  @override
  Widget build(BuildContext context) {
    final user = widget.user;

    // The order here must match the bottom bar indexes
    final pages = [
      // Redraws the feed whenever HomeController calls notifyListeners()
      ListenableBuilder(
        listenable: _controller,
        builder: (context, _) => _buildFeed(),
      ),
      ExploreScreen(user: user),
      CreatePostScreen(
        user: user,
        onPosted: () {
          setState(() => _currentIndex = 0); // go back to the feed
          _refresh(); // so the new post shows up
        },
      ),
      ActivityScreen(
        user: user,
        onSeen: () {
          if (mounted) setState(() => _unreadNotices = 0);
        },
      ),
      ProfileScreen(user: user),
    ];

    return Scaffold(
      appBar: _buildHeader(),
      body: pages[_currentIndex],
      bottomNavigationBar: _buildBottomBar(),
    );
  }
}
