import 'package:flutter/material.dart';

import '../../controllers/explore_controller.dart';
import '../../models/course_group_model.dart';
import '../../models/teacher_model.dart';
import '../../models/user_model.dart';
import '../../utils/app_colors.dart';
import '../widgets/course_card.dart';
import '../widgets/section_header.dart';
import '../widgets/segmented_tabs.dart';
import '../widgets/teacher_card.dart';
import 'course_profile_screen.dart';
import 'teacher_profile_screen.dart';

// Explore tab: search box, All / Teachers / Courses tabs, and the
// teacher and course cards. Data, search and averages are in ExploreController.
class ExploreScreen extends StatefulWidget {
  final UserModel user; // the logged-in user, passed on to profile pages

  const ExploreScreen({super.key, required this.user});

  @override
  State<ExploreScreen> createState() => _ExploreScreenState();
}

class _ExploreScreenState extends State<ExploreScreen> {
  final ExploreController _controller = ExploreController();
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _controller.load();
  }

  @override
  void dispose() {
    _searchController.dispose();
    _controller.dispose();
    super.dispose();
  }

  void _clearSearch() {
    _searchController.clear();
    _controller.search('');
  }

  // Opens the teacher's profile on top of Explore (Back returns here)
  void _openTeacher(TeacherModel teacher) {
    FocusScope.of(context).unfocus(); // hide the keyboard first
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => TeacherProfileScreen(
          teacherId: teacher.id,
          teacherName: teacher.name,
          user: widget.user,
        ),
      ),
    );
  }

  // Opens the course's profile on top of Explore (Back returns here)
  void _openCourse(CourseGroupModel course) {
    FocusScope.of(context).unfocus();
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) =>
            CourseProfileScreen(courseName: course.name, user: widget.user),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // Redraws whenever ExploreController calls notifyListeners()
    return ListenableBuilder(
      listenable: _controller,
      builder: (context, _) {
        return Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
              child: _buildSearchField(),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: SegmentedTabs(
                labels: ExploreController.tabs,
                selectedIndex: _controller.tabIndex,
                onChanged: _controller.selectTab,
              ),
            ),
            const SizedBox(height: 16),
            Expanded(child: _buildBody()),
          ],
        );
      },
    );
  }

  // ---------------- SEARCH FIELD ----------------

  Widget _buildSearchField() {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0A202923),
            blurRadius: 3,
            offset: Offset(0, 1),
          ),
        ],
      ),
      child: TextField(
        controller: _searchController,
        onChanged: _controller.search,
        textInputAction: TextInputAction.search,
        decoration: InputDecoration(
          hintText: 'Search teachers or courses...',
          hintStyle: const TextStyle(color: AppColors.outline),
          prefixIcon: const Icon(Icons.search, color: AppColors.outline),
          // An "x" to clear the search, only when something is typed
          suffixIcon: _controller.isSearching
              ? IconButton(
                  icon: const Icon(Icons.close, color: AppColors.outline),
                  onPressed: _clearSearch,
                )
              : null,
          filled: true,
          fillColor: AppColors.white,
          contentPadding: const EdgeInsets.symmetric(vertical: 12),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide.none,
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide.none,
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: AppColors.primary, width: 1.5),
          ),
        ),
      ),
    );
  }

  // ---------------- LIST ----------------

  Widget _buildBody() {
    if (_controller.isLoading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_controller.errorMessage != null) {
      return _buildError();
    }

    final List<Widget> children;
    switch (_controller.tabIndex) {
      case 1:
        children = _teachersTab();
        break;
      case 2:
        children = _coursesTab();
        break;
      default:
        children = _allTab();
    }

    return RefreshIndicator(
      onRefresh: _controller.load, // pull down to refresh
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        // close the keyboard when the list is scrolled
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        physics: const AlwaysScrollableScrollPhysics(),
        children: children,
      ),
    );
  }

  // "All" tab: best rated teachers and courses, or every match while searching
  List<Widget> _allTab() {
    if (_controller.isSearching) {
      final teachers = _controller.filteredTeachers;
      final courses = _controller.filteredCourses;
      if (teachers.isEmpty && courses.isEmpty) return [_buildEmptySearch()];

      return [
        if (teachers.isNotEmpty) ...[
          SectionHeader(
            icon: Icons.school_outlined,
            title: 'Teachers (${teachers.length})',
          ),
          ..._teacherCards(teachers),
          const SizedBox(height: 14),
        ],
        if (courses.isNotEmpty) ...[
          SectionHeader(
            icon: Icons.auto_stories_outlined,
            title: 'Courses (${courses.length})',
          ),
          ..._courseCards(courses),
        ],
      ];
    }

    return [
      SectionHeader(
        icon: Icons.verified_user_outlined,
        title: 'Top Rated Faculty',
        actionLabel: 'View All',
        onAction: () => _controller.selectTab(1),
      ),
      if (_controller.topTeachers.isEmpty)
        _buildNote('No teacher has been rated yet.')
      else
        ..._teacherCards(_controller.topTeachers),
      const SizedBox(height: 14),
      SectionHeader(
        icon: Icons.auto_stories_outlined,
        title: 'Course Evaluations',
        actionLabel: 'Explore Catalog',
        onAction: () => _controller.selectTab(2),
      ),
      if (_controller.topCourses.isEmpty)
        _buildNote('No course has been rated yet.')
      else
        ..._courseCards(_controller.topCourses),
    ];
  }

  List<Widget> _teachersTab() {
    final teachers = _controller.filteredTeachers;
    if (teachers.isEmpty) {
      return [
        _controller.isSearching
            ? _buildEmptySearch()
            : _buildNote('No teachers yet.'),
      ];
    }
    return [
      _buildCount('${teachers.length} teachers'),
      ..._teacherCards(teachers),
    ];
  }

  List<Widget> _coursesTab() {
    final courses = _controller.filteredCourses;
    if (courses.isEmpty) {
      return [
        _controller.isSearching
            ? _buildEmptySearch()
            : _buildNote('No courses yet.'),
      ];
    }
    return [_buildCount('${courses.length} courses'), ..._courseCards(courses)];
  }

  List<Widget> _teacherCards(List<TeacherModel> teachers) => [
    for (final teacher in teachers)
      TeacherCard(teacher: teacher, onTap: () => _openTeacher(teacher)),
  ];

  List<Widget> _courseCards(List<CourseGroupModel> courses) => [
    for (final course in courses)
      CourseCard(course: course, onTap: () => _openCourse(course)),
  ];

  // ---------------- SMALL STATES ----------------

  Widget _buildCount(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Text(
        text.toUpperCase(),
        style: const TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w600,
          letterSpacing: 0.5,
          color: AppColors.textMedium,
        ),
      ),
    );
  }

  Widget _buildNote(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Text(text, style: const TextStyle(color: AppColors.textGrey)),
    );
  }

  // Shown when the search finds nothing (copy text from the design)
  Widget _buildEmptySearch() {
    return Container(
      padding: const EdgeInsets.all(32),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: const BoxDecoration(
              color: AppColors.surfaceContainerHigh,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.search_off,
              size: 28,
              color: AppColors.outline,
            ),
          ),
          const SizedBox(height: 12),
          const Text(
            'No campus whisper found',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: AppColors.textDark,
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'Try checking spelling or post an anonymous query to kickstart '
            'community reviews.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 13, color: AppColors.textMedium),
          ),
        ],
      ),
    );
  }

  Widget _buildError() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.cloud_off, size: 40, color: AppColors.outline),
            const SizedBox(height: 12),
            Text(
              _controller.errorMessage!,
              textAlign: TextAlign.center,
              style: const TextStyle(color: AppColors.textMedium),
            ),
            const SizedBox(height: 16),
            OutlinedButton(
              onPressed: _controller.retry,
              child: const Text('Try Again'),
            ),
          ],
        ),
      ),
    );
  }
}
