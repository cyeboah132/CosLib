// AUTHENTICATOR/role_picker.dart
//
// First screen shown on app launch.
// Lets the user choose whether they are signing in as a Coordinator
// or a Supervisor, then navigates to the shared LoginPage with that
// role attached.

import 'package:flutter/material.dart';
import 'login.dart';

enum UserRole { coordinator, supervisor }

class RolePickerPage extends StatelessWidget {
  const RolePickerPage({super.key});

  static const Color _maroon = Color(0xFFA31515);
  static const Color _backgroundColor = Color(0xFFF2F2F2);
  static const Color _green = Color(0xFF1E7B34);

  void _selectRole(BuildContext context, UserRole role) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => LoginPage(role: role),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _backgroundColor,
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 28),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                _buildHeader(),
                const SizedBox(height: 56),
                const Text(
                  'Sign in as',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF1A1A2E),
                  ),
                ),
                const SizedBox(height: 20),
                _buildRoleButton(
                  context,
                  label: 'Coordinator',
                  icon: Icons.admin_panel_settings_outlined,
                  role: UserRole.coordinator,
                ),
                const SizedBox(height: 16),
                _buildRoleButton(
                  context,
                  label: 'Supervisor',
                  icon: Icons.badge_outlined,
                  role: UserRole.supervisor,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Row(
      mainAxisSize: MainAxisSize.min,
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
          color: _green,
        ),
        const SizedBox(width: 16),
        const Text(
          'COSLIB\nATTENDANCE',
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

  Widget _buildRoleButton(
    BuildContext context, {
    required String label,
    required IconData icon,
    required UserRole role,
  }) {
    return SizedBox(
      width: double.infinity,
      height: 54,
      child: OutlinedButton(
        onPressed: () => _selectRole(context, role),
        style: OutlinedButton.styleFrom(
          backgroundColor: Colors.white,
          side: const BorderSide(color: _maroon, width: 1.5),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(28),
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: _maroon),
            const SizedBox(width: 10),
            Text(
              label,
              style: const TextStyle(
                color: _maroon,
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
      ),
    );
  }
}