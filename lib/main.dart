// main.dart
//
// App entry point for COSLIB.
//
// Initializes Firebase using the generated firebase_options.dart
// (created by `flutterfire configure`) before the app runs.

import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'firebase_options.dart';
import 'AUTHENTICATOR/role_picker.dart';
import 'SUPERVISOR/homepage.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  runApp(const CoslibApp());
}

class CoslibApp extends StatelessWidget {
  const CoslibApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'COSLIB',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        primaryColor: const Color(0xFFA31515),
        scaffoldBackgroundColor: const Color(0xFFF2F2F2),
        fontFamily: 'Roboto',
        useMaterial3: true,
      ),
      home: const RolePickerPage(),
      routes: {
        '/supervisor-home': (context) {
          final args =
              ModalRoute.of(context)?.settings.arguments as Map<String, String>? ?? {};
          return SupervisorHomePage(
            supervisorRefNumber: args['refNumber'] ?? '',
            supervisorName: args['name'] ?? 'Supervisor',
          );
        },
        // TODO: Add '/coordinator-home' route once CoordinatorHomePage is built
      },
    );
  }
}