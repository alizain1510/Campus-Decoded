import 'package:flutter/material.dart';

import '../../controllers/profile_controller.dart';
import '../../models/user_model.dart';
import '../../utils/app_colors.dart';

class ProfileScreen extends StatefulWidget {
  final UserModel user;

  const ProfileScreen({super.key, required this.user});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final ProfileController _controller = ProfileController();

  @override
  void initState() {
    super.initState();
    _controller
        .loadPostCount(widget.user.id)
        .catchError((e) => debugPrint('Could not load post count: $e'));
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  // One row of details: icon, label, value
  Widget _infoRow(IconData icon, String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        children: [
          Icon(icon, color: AppColors.primary),
          const SizedBox(width: 12),
          Text(label, style: const TextStyle(color: AppColors.textGrey)),
          const Spacer(),
          Flexible(
            child: Text(
              value,
              style: const TextStyle(
                fontWeight: FontWeight.w600,
                color: AppColors.textDark,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _logout() async {
    await _controller.logout();
    if (!mounted) return;
    Navigator.pushNamedAndRemoveUntil(context, '/login', (route) => false);
  }

  @override
  Widget build(BuildContext context) {
    final user = widget.user;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        children: [
          const SizedBox(height: 10),
          const CircleAvatar(
            radius: 44,
            backgroundColor: AppColors.sage,
            child: Icon(Icons.person, size: 48, color: AppColors.primary),
          ),
          const SizedBox(height: 14),
          Text(
            user.fullName,
            style: const TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.bold,
              color: AppColors.deepGreen,
            ),
          ),
          const SizedBox(height: 8),
          // The ID everyone else sees
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
            decoration: BoxDecoration(
              color: AppColors.sage,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              user.anonymousId,
              style: const TextStyle(
                fontWeight: FontWeight.w600,
                color: AppColors.deepGreen,
              ),
            ),
          ),
          const SizedBox(height: 24),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
            decoration: BoxDecoration(
              color: AppColors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.border),
            ),
            child: Column(
              children: [
                _infoRow(
                  Icons.badge_outlined,
                  'Anonymous ID',
                  user.anonymousId,
                ),
                const Divider(height: 1, color: AppColors.border),
                _infoRow(Icons.email_outlined, 'Email', user.email),
                const Divider(height: 1, color: AppColors.border),
                // Redraws when ProfileController has loaded the count
                ListenableBuilder(
                  listenable: _controller,
                  builder: (context, _) => _infoRow(
                    Icons.edit_note,
                    'Posts written',
                    '${_controller.postCount}',
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          const Text(
            'Your name and email are private. Other students only see your anonymous ID.',
            textAlign: TextAlign.center,
            style: TextStyle(color: AppColors.textGrey, fontSize: 13),
          ),
          const SizedBox(height: 24),
          OutlinedButton.icon(
            onPressed: _logout,
            icon: const Icon(Icons.logout),
            label: const Text('Log Out'),
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.error,
              minimumSize: const Size.fromHeight(48),
              side: const BorderSide(color: AppColors.error),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
