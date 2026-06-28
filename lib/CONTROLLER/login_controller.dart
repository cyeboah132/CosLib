// CONTROLLER/login_controller.dart
//
// Holds the business logic for authentication.
// UI screens (AUTHENTICATOR/login.dart) call into this controller
// instead of talking to Firebase directly.
//
// Auth model: reference numbers are NOT Firebase Auth emails. Credentials
// are stored in Firestore, in a "users" collection, one document per user:
//   {
//     "referenceNumber": "STU12345",
//     "passwordHash": "<sha256 hex>",
//     "role": "supervisor" | "coordinator",
//     "name": "..."
//   }
//
// Passwords are never stored or compared in plain text. We hash the
// entered password with SHA-256 and compare it against passwordHash.
// This is a reasonable baseline for a student project, but for a real
// production deployment, a proper backend-side auth service (with
// salting + a slow hash like bcrypt/argon2) is stronger than hashing
// purely on the client and comparing in Firestore rules-protected reads.

import 'dart:convert';
import 'package:crypto/crypto.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../AUTHENTICATOR/role_picker.dart';

class LoginController {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  /// Attempts to sign the user in with a reference number and password
  /// for the given role (coordinator or supervisor).
  ///
  /// Returns a Map with keys: 'success' (bool), 'refNumber' (string), 'name' (string)
  /// If success is false, refNumber and name are null/empty.
  Future<Map<String, dynamic>> signIn({
    required String referenceNumber,
    required String password,
    required UserRole role,
  }) async {
    final roleString = role == UserRole.coordinator ? 'coordinator' : 'supervisor';

    final querySnapshot = await _firestore
        .collection('users')
        .where('referenceNumber', isEqualTo: referenceNumber)
        .where('role', isEqualTo: roleString)
        .limit(1)
        .get();

    if (querySnapshot.docs.isEmpty) {
      // No user found with this reference number for this role.
      return {'success': false, 'refNumber': null, 'name': null};
    }

    final userDoc = querySnapshot.docs.first;
    final storedHash = userDoc.data()['passwordHash'] as String?;
    final userName = userDoc.data()['name'] as String? ?? 'Unknown';

    if (storedHash == null) {
      return {'success': false, 'refNumber': null, 'name': null};
    }

    final enteredHash = _hashPassword(password);

    if (enteredHash == storedHash) {
      return {
        'success': true,
        'refNumber': referenceNumber,
        'name': userName,
      };
    }

    return {'success': false, 'refNumber': null, 'name': null};
  }

  /// Hashes a plain-text password using SHA-256.
  /// Used both when checking login and when a Coordinator creates
  /// a new Supervisor/Coordinator account.
  String _hashPassword(String password) {
    final bytes = utf8.encode(password);
    final digest = sha256.convert(bytes);
    return digest.toString();
  }
}