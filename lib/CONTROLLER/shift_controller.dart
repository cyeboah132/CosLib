// CONTROLLER/shift_controller.dart
//
// Handles all shift-related logic: schedule lookup, sign-in/out,
// and handover code generation and validation.
// GPS verification is paused for now.

import 'package:cloud_firestore/cloud_firestore.dart';
import 'dart:math';

class ShiftController {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  /// Fetches today's schedule for the given supervisor.
  /// Returns a map with venue, dayOfWeek, startTime, endTime, or null if no schedule.
  Future<Map<String, dynamic>?> getTodaySchedule(String supervisorRefNumber) async {
    final now = DateTime.now();
    final dayOfWeek = _getDayOfWeekName(now.weekday);

    final querySnapshot = await _firestore
        .collection('schedules')
        .where('assignedSupervisorRefNumber', isEqualTo: supervisorRefNumber)
        .where('dayOfWeek', isEqualTo: dayOfWeek)
        .limit(1)
        .get();

    if (querySnapshot.docs.isEmpty) return null;

    return querySnapshot.docs.first.data();
  }

  /// Checks if the supervisor has an active (non-completed) shift today.
  /// Returns the shift doc data if found, null otherwise.
  Future<Map<String, dynamic>?> getActiveTodayShift(String supervisorRefNumber) async {
    final todayDate = _formatDate(DateTime.now());

    final querySnapshot = await _firestore
        .collection('shifts')
        .where('supervisorRefNumber', isEqualTo: supervisorRefNumber)
        .where('date', isEqualTo: todayDate)
        .where('status', whereIn: ['signed_in', 'pending_handover'])
        .limit(1)
        .get();

    if (querySnapshot.docs.isEmpty) return null;

    // Return doc data along with the doc ID for later updates
    return {
      ...querySnapshot.docs.first.data(),
      'docId': querySnapshot.docs.first.id,
    };
  }

  /// Records a supervisor sign-in: creates a new shift document.
  /// Returns {'success': true, 'docId': '...'} or {'success': false, 'error': '...'}.
  Future<Map<String, dynamic>> signIn({
    required String supervisorRefNumber,
    required String venue,
    required String scheduleId,
  }) async {
    try {
      final todayDate = _formatDate(DateTime.now());

      final shiftDoc = await _firestore.collection('shifts').add({
        'scheduleId': scheduleId,
        'venue': venue,
        'date': todayDate,
        'supervisorRefNumber': supervisorRefNumber,
        'signInTime': FieldValue.serverTimestamp(),
        'signOutTime': null,
        'handoverCode': null,
        'handoverConfirmedBy': null,
        'status': 'signed_in',
      });

      return {'success': true, 'docId': shiftDoc.id};
    } catch (e) {
      return {'success': false, 'error': 'Failed to sign in: $e'};
    }
  }

  /// Generates a handover code and updates the shift to pending_handover.
  /// Returns {'success': true, 'code': '483920'} or {'success': false, 'error': '...'}.
  Future<Map<String, dynamic>> generateHandoverCode(String shiftDocId) async {
    try {
      final code = _generateRandomCode();

      await _firestore.collection('shifts').doc(shiftDocId).update({
        'handoverCode': code,
        'status': 'pending_handover',
      });

      return {'success': true, 'code': code};
    } catch (e) {
      return {'success': false, 'error': 'Failed to generate code: $e'};
    }
  }

  /// Validates a handover code for a venue/date and confirms the takeover.
  /// The next supervisor enters the code, this method:
  /// 1. Finds the pending shift with this code
  /// 2. Marks it completed, sets signOutTime
  /// 3. Records which supervisor took over (handoverConfirmedBy)
  /// Returns {'valid': true} or {'valid': false, 'error': '...'}.
  Future<Map<String, dynamic>> validateHandoverCode({
    required String code,
    required String venue,
    required String nextSupervisorRefNumber,
  }) async {
    try {
      final todayDate = _formatDate(DateTime.now());

      final querySnapshot = await _firestore
          .collection('shifts')
          .where('venue', isEqualTo: venue)
          .where('date', isEqualTo: todayDate)
          .where('handoverCode', isEqualTo: code)
          .where('status', isEqualTo: 'pending_handover')
          .limit(1)
          .get();

      if (querySnapshot.docs.isEmpty) {
        return {'valid': false, 'error': 'Invalid or expired handover code.'};
      }

      final shiftDoc = querySnapshot.docs.first;
      await shiftDoc.reference.update({
        'handoverConfirmedBy': nextSupervisorRefNumber,
        'signOutTime': FieldValue.serverTimestamp(),
        'status': 'completed',
      });

      return {'valid': true};
    } catch (e) {
      return {'valid': false, 'error': 'Failed to validate code: $e'};
    }
  }

  /// Checks if there's a pending handover waiting for this venue/date.
  /// The incoming supervisor's homepage will show "Enter handover code"
  /// section if this returns true.
  Future<bool> hasPendingHandover(String venue) async {
    try {
      final todayDate = _formatDate(DateTime.now());

      final querySnapshot = await _firestore
          .collection('shifts')
          .where('venue', isEqualTo: venue)
          .where('date', isEqualTo: todayDate)
          .where('status', isEqualTo: 'pending_handover')
          .limit(1)
          .get();

      return querySnapshot.docs.isNotEmpty;
    } catch (e) {
      return false;
    }
  }

  // --- Helpers ---

  String _getDayOfWeekName(int weekday) {
    const days = [
      'MONDAY',
      'TUESDAY',
      'WEDNESDAY',
      'THURSDAY',
      'FRIDAY',
      'SATURDAY',
      'SUNDAY',
    ];
    return days[weekday - 1];
  }

  String _formatDate(DateTime date) {
    return '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
  }

  String _generateRandomCode() {
    const chars = '0123456789';
    final random = Random();
    return List.generate(6, (index) => chars[random.nextInt(chars.length)]).join();
  }
}