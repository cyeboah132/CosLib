// SUPERVISOR/homepage.dart
//
// Supervisor home screen showing today's schedule, sign-in/out buttons,
// and handover code exchange.

// ignore_for_file: dead_code

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import '../CONTROLLER/shift_controller.dart';
import 'package:intl/intl.dart';

class SupervisorHomePage extends StatefulWidget {
  final String supervisorRefNumber;
  final String supervisorName;

  const SupervisorHomePage({
    super.key,
    required this.supervisorRefNumber,
    required this.supervisorName,
  });

  @override
  State<SupervisorHomePage> createState() => _SupervisorHomePageState();
}

class _SupervisorHomePageState extends State<SupervisorHomePage> {
  final ShiftController _shiftController = ShiftController();
  final _handoverCodeController = TextEditingController();

  Map<String, dynamic>? _todaySchedule;
  Map<String, dynamic>? _activeShift;
  bool _isLoading = true;
  String? _errorMessage;
  String? _generatedCode;
  bool _showHandoverCodeInput = false;

  static const Color _maroon = Color(0xFFA31515);
  static const Color _backgroundColor = Color(0xFFF2F2F2);

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() => _isLoading = true);

    try {
      final schedule = await _shiftController.getTodaySchedule(widget.supervisorRefNumber);
      final activeShift = await _shiftController.getActiveTodayShift(widget.supervisorRefNumber);

      if (schedule != null) {
        // Check if there's a pending handover for this venue (incoming supervisor scenario)
        final hasPending = await _shiftController.hasPendingHandover(schedule['venue']);
        setState(() {
          _todaySchedule = schedule;
          _activeShift = activeShift;
          _showHandoverCodeInput = hasPending && activeShift == null;
          _isLoading = false;
        });
      } else {
        setState(() {
          _errorMessage = 'No shift scheduled for today.';
          _isLoading = false;
        });
      }
    } catch (e) {
      setState(() {
        _errorMessage = 'Error loading schedule: $e';
        _isLoading = false;
      });
    }
  }

  @override
  void dispose() {
    _handoverCodeController.dispose();
    super.dispose();
  }

  Future<void> _handleSignIn() async {
    setState(() => _isLoading = true);

    // Validate handover code if there's a pending one waiting
    if (_showHandoverCodeInput) {
      final code = _handoverCodeController.text.trim();
      if (code.isEmpty) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Please enter the handover code')),
        );
        return;
      }

      // Validate the code
      final result = await _shiftController.validateHandoverCode(
        code: code,
        venue: _todaySchedule!['venue'],
        nextSupervisorRefNumber: widget.supervisorRefNumber,
      );

      if (!result['valid']) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(result['error'] ?? 'Invalid code')),
        );
        return;
      }

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Handover confirmed! You are now signed in.')),
      );
    }

    // Record sign-in
    final signInResult = await _shiftController.signIn(
      supervisorRefNumber: widget.supervisorRefNumber,
      venue: _todaySchedule!['venue'],
      scheduleId: '', // In a real app, include the schedule doc ID
    );

    if (!mounted) return;
    setState(() => _isLoading = false);

    if (!signInResult['success']) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(signInResult['error'] ?? 'Sign-in failed')),
      );
      return;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Signed in successfully!')),
    );

    // Reload shift state
    _loadData();
  }

  Future<void> _handleEndAttendance() async {
    if (_activeShift == null || _activeShift!['docId'] == null) return;

    // Generate handover code
    final codeResult = await _shiftController.generateHandoverCode(_activeShift!['docId']);

    if (!codeResult['success']) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(codeResult['error'] ?? 'Failed to generate code')),
      );
      return;
    }

    setState(() => _generatedCode = codeResult['code']);

    // Show code in a dialog
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        title: const Text('Handover Code'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'Share this code with the next supervisor:',
              style: TextStyle(fontSize: 14),
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.grey[100],
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.grey[300]!),
              ),
              child: Text(
                _generatedCode ?? '------',
                style: const TextStyle(
                  fontSize: 32,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 4,
                  fontFamily: 'Courier',
                ),
                textAlign: TextAlign.center,
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              'They must enter this code before signing in.',
              style: TextStyle(fontSize: 12, color: Colors.grey),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              _loadData(); // Refresh UI to show pending_handover state
            },
            child: const Text('Done'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _backgroundColor,
      body: SafeArea(
        child: _isLoading
            ? const Center(child: CircularProgressIndicator())
            : _errorMessage != null
                ? _buildErrorScreen()
                : SingleChildScrollView(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildTopBar(),
                        const SizedBox(height: 24),
                        _buildScheduleCard(),
                        const SizedBox(height: 24),
                        if (_showHandoverCodeInput) _buildHandoverCodeInput(),
                        if (_showHandoverCodeInput) const SizedBox(height: 16),
                        _buildActionButton(),
                        const SizedBox(height: 24),
                        _buildBottomNav(),
                      ],
                    ),
                  ),
      ),
    );
  }

  Widget _buildTopBar() {
    return Row(
      children: [
        Container(
          width: 48,
          height: 48,
          decoration: BoxDecoration(
            color: Colors.orange,
            borderRadius: BorderRadius.circular(8),
          ),
          child: const Icon(Icons.person, color: Colors.white),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Welcome back',
                style: TextStyle(
                  fontSize: 12,
                  color: Colors.grey,
                ),
              ),
              Text(
                widget.supervisorName,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 2),
              const Text(
                'Verified',
                style: TextStyle(
                  fontSize: 12,
                  color: Colors.green,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
        IconButton(
          icon: const Icon(Icons.notifications_outlined),
          onPressed: () {},
        ),
      ],
    );
  }

  Widget _buildScheduleCard() {
    if (_todaySchedule == null) {
      return Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.grey[100],
          borderRadius: BorderRadius.circular(12),
        ),
        child: const Text('No schedule for today'),
      );
    }

    final schedule = _todaySchedule!;
    final venue = schedule['venue'] ?? 'Unknown Venue';
    final day = schedule['dayOfWeek'] ?? 'Unknown';
    final startTime = schedule['startTime'] ?? '--:--';
    final endTime = schedule['endTime'] ?? '--:--';
    final signedIn = _activeShift != null && _activeShift!['status'] == 'signed_in';
    final signInTime = _activeShift?['signInTime'];

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: _maroon,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(8),
            ),
            child: const Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.school, size: 20, color: Colors.orange),
                SizedBox(width: 8),
                Text(
                  'KNUST ATTENDANCE',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Text(
            signedIn
                ? 'You signed in at ${_formatTime(signInTime)}'
                : 'Your next shift will appear here after shift start',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 16,
              fontWeight: FontWeight.bold,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 16),
          _buildScheduleField('Venue:', venue),
          const SizedBox(height: 12),
          _buildScheduleField('Day:', day),
          const SizedBox(height: 12),
          _buildScheduleField(
            'Time:',
            '$startTime - $endTime',
          ),
          const SizedBox(height: 12),
          _buildScheduleField('Current Time:', _getCurrentTime()),
        ],
      ),
    );
  }

  Widget _buildScheduleField(String label, String value) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        border: Border.all(color: Colors.white24),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: const TextStyle(
              color: Colors.white70,
              fontSize: 14,
            ),
          ),
          Text(
            value,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 14,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHandoverCodeInput() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.blue[50],
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.blue[200]!),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Handover Code',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _handoverCodeController,
            decoration: InputDecoration(
              hintText: 'Enter 6-digit code',
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
            maxLength: 6,
          ),
          const SizedBox(height: 8),
          const Text(
            'Ask the previous supervisor for the handover code.',
            style: TextStyle(fontSize: 12, color: Colors.grey),
          ),
        ],
      ),
    );
  }

  Widget _buildActionButton() {
    final isSignedIn = _activeShift != null && _activeShift!['status'] == 'signed_in';
    final isPendingHandover = _activeShift != null && _activeShift!['status'] == 'pending_handover';

    final buttonLabel = isPendingHandover
        ? 'Waiting for Next Supervisor'
        : isSignedIn
            ? 'End Attendance'
            : 'Sign In';

    final buttonAction = isPendingHandover
        ? null
        : (isSignedIn ? _handleEndAttendance : _handleSignIn);

    return SizedBox(
      width: double.infinity,
      height: 56,
      child: ElevatedButton(
        onPressed: buttonAction,
        style: ElevatedButton.styleFrom(
          backgroundColor: _maroon,
          disabledBackgroundColor: Colors.grey,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(28),
          ),
        ),
        child: Text(
          buttonLabel,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 16,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
    );
  }

  Widget _buildBottomNav() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceAround,
      children: [
        _buildNavItem(Icons.home, 'Home', true),
        _buildNavItem(Icons.explore, 'Discover', false),
        _buildNavItem(Icons.swap_horiz, 'Swap', false),
        _buildNavItem(Icons.person, 'Profile', false),
      ],
    );
  }

  Widget _buildNavItem(IconData icon, String label, bool active) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(
          icon,
          color: active ? _maroon : Colors.grey,
          size: 28,
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: TextStyle(
            fontSize: 12,
            color: active ? _maroon : Colors.grey,
            fontWeight: active ? FontWeight.bold : FontWeight.normal,
          ),
        ),
      ],
    );
  }

  Widget _buildErrorScreen() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.error_outline, size: 48, color: Colors.red),
          const SizedBox(height: 16),
          Text(
            _errorMessage ?? 'An error occurred',
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 14),
          ),
          const SizedBox(height: 16),
          ElevatedButton(
            onPressed: _loadData,
            child: const Text('Retry'),
          ),
        ],
      ),
    );
  }

  String _getCurrentTime() {
    return DateFormat('HH:mm').format(DateTime.now());
  }

  String _formatTime(dynamic timestamp) {
    if (timestamp == null) return '--:--';
    if (timestamp is Timestamp) {
      return DateFormat('HH:mm').format(timestamp.toDate());
    }
    return '--:--';
  }
}