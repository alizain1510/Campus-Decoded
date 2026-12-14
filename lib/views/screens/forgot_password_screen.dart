import 'package:flutter/material.dart';

import '../../controllers/auth_controller.dart';
import '../../utils/app_colors.dart';
import '../../utils/validators.dart';
import '../widgets/custom_text_field.dart';
import '../widgets/loading_button.dart';

// Sends a password reset link to the user's email.
// The link opens a Firebase page where they type a new password,
// then they come back and log in with it.
class ForgotPasswordScreen extends StatefulWidget {
  // The email typed on the Login screen (if any), so the user doesn't retype it
  final String? initialEmail;

  const ForgotPasswordScreen({super.key, this.initialEmail});

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _emailController;
  final AuthController _controller = AuthController();
  bool _linkSent = false; // switches the screen to the "check your inbox" view

  @override
  void initState() {
    super.initState();
    _emailController = TextEditingController(text: widget.initialEmail ?? '');
  }

  @override
  void dispose() {
    _emailController.dispose();
    _controller.dispose();
    super.dispose();
  }

  Future<void> _sendLink() async {
    // The form only exists on the first view (not on the "check your inbox" view)
    final form = _formKey.currentState;
    if (form != null && !form.validate()) return;

    final isResend = _linkSent;

    try {
      await _controller.sendPasswordReset(_emailController.text);
      if (!mounted) return;
      setState(() => _linkSent = true);
      if (isResend) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Reset link sent again')));
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(e.toString())));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: AppColors.background,
        elevation: 0,
        iconTheme: const IconThemeData(color: AppColors.deepGreen),
      ),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            // Redraws when the controller's isLoading changes
            child: ListenableBuilder(
              listenable: _controller,
              builder: (context, _) =>
                  _linkSent ? _buildSentView() : _buildForm(),
            ),
          ),
        ),
      ),
    );
  }

  // Step 1: ask for the email
  Widget _buildForm() {
    return Form(
      key: _formKey,
      child: Column(
        children: [
          const Icon(Icons.lock_reset, size: 72, color: AppColors.primary),
          const SizedBox(height: 16),
          const Text(
            'Forgot Password?',
            style: TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.bold,
              color: AppColors.deepGreen,
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'Enter your university email and we will send you a link '
            'to set a new password.',
            textAlign: TextAlign.center,
            style: TextStyle(color: AppColors.textGrey),
          ),
          const SizedBox(height: 28),
          CustomTextField(
            controller: _emailController,
            label: 'University Email',
            icon: Icons.email_outlined,
            keyboardType: TextInputType.emailAddress,
            validator: Validators.universityEmail,
          ),
          const SizedBox(height: 24),
          LoadingButton(
            label: 'Send Reset Link',
            isLoading: _controller.isLoading,
            onPressed: _sendLink,
          ),
          const SizedBox(height: 16),
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Back to Log In'),
          ),
        ],
      ),
    );
  }

  // Step 2: tell the user to check their inbox
  Widget _buildSentView() {
    return Column(
      children: [
        const Icon(
          Icons.mark_email_read_outlined,
          size: 72,
          color: AppColors.primary,
        ),
        const SizedBox(height: 16),
        const Text(
          'Check Your Email',
          style: TextStyle(
            fontSize: 28,
            fontWeight: FontWeight.bold,
            color: AppColors.deepGreen,
          ),
        ),
        const SizedBox(height: 12),
        Text(
          // Firebase does not tell us if the account exists (for privacy),
          // so the message says "if".
          'If an account exists for ${_emailController.text.trim()}, '
          'we sent it a password reset link.\n\n'
          'Open the link, choose a new password, then log in with it. '
          '(Check your Junk/Spam folder too.)',
          textAlign: TextAlign.center,
          style: const TextStyle(color: AppColors.textGrey),
        ),
        const SizedBox(height: 28),
        ElevatedButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Back to Log In'),
        ),
        const SizedBox(height: 8),
        TextButton(
          onPressed: _controller.isLoading ? null : _sendLink,
          child: const Text('Resend Link'),
        ),
      ],
    );
  }
}
