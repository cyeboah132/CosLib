// AUTHENTICATOR/login.dart
//
// Login screen UI for COSLIB.
// Matches the "KNUST ATTENDANCE" design: logo + title, reference number
// field, password field with visibility toggle, Sign In button, and a
// "Forgot password?" link.
//
// This file is UI + light validation only. All backend/auth logic lives
// in CONTROLLER/login_controller.dart.

import 'package:flutter/material.dart';
import '../CONTROLLER/login_controller.dart';
import 'role_picker.dart';

class LoginPage extends StatefulWidget {
  final UserRole role;

  const LoginPage({super.key, required this.role});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _formKey = GlobalKey<FormState>();
  final _referenceController = TextEditingController();
  final _passwordController = TextEditingController();

  final LoginController _loginController = LoginController();

  bool _obscurePassword = true;
  bool _isLoading = false;

  static const Color _maroon = Color(0xFFA31515);
  static const Color _backgroundColor = Color(0xFFF2F2F2);
  static const Color _fieldFillColor = Color(0xFFFAFAFA);
  static const Color _labelColor = Color(0xFF1A1A2E);

  @override
  void dispose() {
    _referenceController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _handleSignIn() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);

    final result = await _loginController.signIn(
      referenceNumber: _referenceController.text.trim(),
      password: _passwordController.text,
      role: widget.role,
    );

    if (!mounted) return;
    setState(() => _isLoading = false);

    if (result['success'] == true) {
      final refNumber = result['refNumber'] as String;
      final name = result['name'] as String;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Signed in successfully')),
      );

      // Navigate to the appropriate home screen based on role.
      if (widget.role == UserRole.supervisor) {
        Navigator.of(context).pushReplacementNamed(
          '/supervisor-home',
          arguments: {'refNumber': refNumber, 'name': name},
        );
      } else {
        Navigator.of(context).pushReplacementNamed(
          '/coordinator-home',
          arguments: {'refNumber': refNumber, 'name': name},
        );
      }
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Invalid reference number or password')),
      );
    }
  }

  void _handleForgotPassword() {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Forgot password flow not set up yet')),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _backgroundColor,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 24),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  _buildHeader(),
                  const SizedBox(height: 40),
                  _buildLabel('Reference:'),
                  const SizedBox(height: 8),
                  _buildReferenceField(),
                  const SizedBox(height: 24),
                  _buildLabel('Password:'),
                  const SizedBox(height: 8),
                  _buildPasswordField(),
                  const SizedBox(height: 32),
                  _buildSignInButton(),
                  const SizedBox(height: 20),
                  _buildForgotPassword(),
                  const SizedBox(height: 32),
                  _buildFooter(),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Image.asset(
          'assets/images/knust_logo.png',
          width: 56,
          height: 56,
          errorBuilder: (context, error, stackTrace) => Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              color: Colors.grey[300],
              borderRadius: BorderRadius.circular(8),
            ),
            child: const Icon(Icons.school, color: Colors.grey),
          ),
        ),
        const SizedBox(width: 16),
        Container(
          width: 3,
          height: 48,
          color: const Color(0xFF1E7B34),
        ),
        const SizedBox(width: 16),
        const Text(
          'KNUST\nATTENDANCE',
          style: TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.bold,
            color: Colors.black,
            height: 1.15,
          ),
        ),
      ],
    );
  }

  Widget _buildLabel(String text) {
    return Text(
      text,
      style: const TextStyle(
        fontSize: 15,
        fontWeight: FontWeight.w600,
        color: _labelColor,
      ),
    );
  }

  Widget _buildReferenceField() {
    return TextFormField(
      controller: _referenceController,
      keyboardType: TextInputType.text,
      decoration: _fieldDecoration('Enter your reference number'),
      validator: (value) {
        if (value == null || value.trim().isEmpty) {
          return 'Reference number is required';
        }
        return null;
      },
    );
  }

  Widget _buildPasswordField() {
    return TextFormField(
      controller: _passwordController,
      obscureText: _obscurePassword,
      decoration: _fieldDecoration('Enter your password').copyWith(
        suffixIcon: IconButton(
          icon: Icon(
            _obscurePassword ? Icons.visibility_off_outlined : Icons.visibility_outlined,
            color: Colors.grey[600],
          ),
          onPressed: () {
            setState(() => _obscurePassword = !_obscurePassword);
          },
        ),
      ),
      validator: (value) {
        if (value == null || value.isEmpty) {
          return 'Password is required';
        }
        return null;
      },
    );
  }

  InputDecoration _fieldDecoration(String hint) {
    return InputDecoration(
      hintText: hint,
      hintStyle: TextStyle(color: Colors.grey[500], fontSize: 15),
      filled: true,
      fillColor: _fieldFillColor,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: Colors.grey[300]!),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: Colors.grey[300]!),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: _maroon),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Colors.redAccent),
      ),
    );
  }

  Widget _buildSignInButton() {
    return SizedBox(
      width: double.infinity,
      height: 54,
      child: ElevatedButton(
        onPressed: _isLoading ? null : _handleSignIn,
        style: ElevatedButton.styleFrom(
          backgroundColor: _maroon,
          disabledBackgroundColor: _maroon.withValues(alpha: 0.6),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(28),
          ),
          elevation: 0,
        ),
        child: _isLoading
            ? const SizedBox(
                width: 22,
                height: 22,
                child: CircularProgressIndicator(
                  color: Colors.white,
                  strokeWidth: 2.5,
                ),
              )
            : const Text(
                'Sign In',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 17,
                  fontWeight: FontWeight.bold,
                ),
              ),
      ),
    );
  }

  Widget _buildForgotPassword() {
    return Center(
      child: TextButton(
        onPressed: _handleForgotPassword,
        child: const Text(
          'Forgot password?',
          style: TextStyle(
            color: _maroon,
            fontSize: 15,
            fontWeight: FontWeight.w500,
          ),
        ),
      ),
    );
  }

  Widget _buildFooter() {
    return Center(
      child: Text(
        'From Senate',
        style: TextStyle(
          color: Colors.grey[500],
          fontSize: 12,
          fontWeight: FontWeight.w400,
        ),
      ),
    );
  }
}