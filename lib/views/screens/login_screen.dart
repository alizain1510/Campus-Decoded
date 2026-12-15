import 'package:flutter/material.dart';

import '../../controllers/auth_controller.dart';
import '../../utils/app_colors.dart';
import '../../utils/app_exception.dart';
import '../../utils/validators.dart';
import '../widgets/custom_text_field.dart';
import '../widgets/loading_button.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final AuthController _controller = AuthController();

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    _controller.dispose();
    super.dispose();
  }

  Future<void> _login() async {
    // Stop if any field is invalid
    if (!_formKey.currentState!.validate()) return;

    try {
      final user = await _controller.login(
        _emailController.text,
        _passwordController.text,
      );
      if (!mounted) return;
      // Admin Panel for the admin, Home for students (with the user)
      Navigator.pushReplacementNamed(
        context,
        user.isAdmin ? '/admin' : '/home',
        arguments: user,
      );
    } on EmailNotVerifiedException {
      if (!mounted) return;
      _showNotVerifiedDialog();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(e.toString())));
    }
  }

  // Shown when the account exists but the email link was not clicked yet
  void _showNotVerifiedDialog() {
    final email = _emailController.text.trim();
    final password = _passwordController.text;

    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Email not verified'),
        content: Text(
          'Please verify your email first. Open the link we sent to $email, '
          'then log in again.',
        ),
        actions: [
          TextButton(
            onPressed: () async {
              Navigator.pop(dialogContext);
              await _resendVerification(email, password);
            },
            child: const Text('Resend Link'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  Future<void> _resendVerification(String email, String password) async {
    String message;
    try {
      await _controller.resendVerificationEmail(email, password);
      message = 'Verification link sent to $email';
    } catch (e) {
      message = e.toString();
    }
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Form(
              key: _formKey,
              child: Column(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(20),
                    child: Image.asset(
                      'assets/images/logo.png',
                      width: 90,
                      height: 90,
                    ),
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'Welcome Back',
                    style: TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.bold,
                      color: AppColors.deepGreen,
                    ),
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'Every Student Has A Voice.',
                    style: TextStyle(color: AppColors.textGrey),
                  ),
                  const SizedBox(height: 32),
                  CustomTextField(
                    controller: _emailController,
                    label: 'Email',
                    icon: Icons.email_outlined,
                    keyboardType: TextInputType.emailAddress,
                    validator: Validators.email,
                  ),
                  const SizedBox(height: 16),
                  CustomTextField(
                    controller: _passwordController,
                    label: 'Password',
                    icon: Icons.lock_outline,
                    isPassword: true,
                    validator: Validators.password,
                  ),
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton(
                      // Opens the Forgot Password screen with the typed email
                      onPressed: () => Navigator.pushNamed(
                        context,
                        '/forgot-password',
                        arguments: _emailController.text.trim(),
                      ),
                      child: const Text('Forgot Password?'),
                    ),
                  ),
                  const SizedBox(height: 8),
                  // Redraws when the controller's isLoading changes
                  ListenableBuilder(
                    listenable: _controller,
                    builder: (context, _) => LoadingButton(
                      label: 'Log In',
                      isLoading: _controller.isLoading,
                      onPressed: _login,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Text("Don't have an account?"),
                      TextButton(
                        onPressed: () =>
                            Navigator.pushNamed(context, '/signup'),
                        child: const Text('Sign Up'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
