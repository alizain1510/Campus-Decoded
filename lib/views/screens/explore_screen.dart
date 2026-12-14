import 'package:flutter/material.dart';
import '../../controllers/explore_controller.dart';
import '../../utils/app_colors.dart';
import '../widgets/course_card.dart';
import '../widgets/teacher_card.dart';

// Explore tab: static (non-clickable) teacher and course cards.
// The data and average ratings come from ExploreController.
class ExploreScreen extends StatefulWidget {
  const ExploreScreen({super.key});

  @override
  State<ExploreScreen> createState() => _ExploreScreenState();
}

class _ExploreScreenState extends State<ExploreScreen> {
  final ExploreController _controller = ExploreController();

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    try {
      await _controller.load();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not load data: $e')),
      );
    }
  }

  // Section heading like "Teachers"
  Widget _sectionTitle(String title, IconData icon) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        children: [
          Icon(icon, color: AppColors.primary),
          const SizedBox(width: 8),
          Text(
            title,
            style: const TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: AppColors.deepGreen,
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // Redraws when ExploreController calls notifyListeners()
    return ListenableBuilder(
      listenable: _controller,
      builder: (context, _) {
        if (_controller.isLoading) {
          return const Center(child: CircularProgressIndicator());
        }

        return ListView(
          padding: const EdgeInsets.all(20),
          children: [
            _sectionTitle('Teachers', Icons.school_outlined),
            for (final teacher in _controller.teachers)
              TeacherCard(teacher: teacher),
            const SizedBox(height: 12),
            _sectionTitle('Courses', Icons.menu_book_outlined),
            for (final course in _controller.courses) CourseCard(course: course),
          ],
        );
      },
    );
  }
}
