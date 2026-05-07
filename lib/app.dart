import 'package:flutter/material.dart';
import 'package:student_club_app/constants/app_colors.dart';
import 'package:student_club_app/screens/auth/auth_gate.dart';

class StudentClubApp extends StatelessWidget {
  const StudentClubApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Student Club App',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        fontFamily: 'Arial',
        colorScheme: ColorScheme.fromSeed(seedColor: AppColors.primary),
        scaffoldBackgroundColor: AppColors.background,
      ),
      home: const AuthGate(),
    );
  }
}
