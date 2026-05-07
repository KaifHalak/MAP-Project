import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import 'package:student_club_app/screens/admin/admin_main_screen.dart';
import 'package:student_club_app/screens/auth/auth_screen.dart';
import 'package:student_club_app/screens/student/student_main_screen.dart';

class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  bool isGraduateEmail(String email) {
    return email.toLowerCase().trim().endsWith('@graduate.utm.my');
  }

  Future<Map<String, dynamic>?> getUserData(String uid) async {
    final doc = await FirebaseFirestore.instance
        .collection('users')
        .doc(uid)
        .get();

    if (!doc.exists) {
      return null;
    }

    return doc.data();
  }

  Future<void> logout() async {
    await FirebaseAuth.instance.signOut();
  }

  Future<void> createMissingUserProfile(User user) async {
    final email = user.email ?? '';

    await FirebaseFirestore.instance.collection('users').doc(user.uid).set({
      'uid': user.uid,
      'name': user.displayName ?? 'Student',
      'email': email,
      'role': 'student',
      'status': 'approved',
      'approved': true,
      'joinedGroups': [],
      'joinedClubs': [],
      'joinedEvents': [],
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: FirebaseAuth.instance.authStateChanges(),
      builder: (context, authSnapshot) {
        if (authSnapshot.connectionState == ConnectionState.waiting) {
          return const LoadingScreen();
        }

        final user = authSnapshot.data;

        if (user == null) {
          return const AuthScreen();
        }

        final email = user.email ?? '';

        if (!isGraduateEmail(email)) {
          return InvalidEmailScreen(email: email, onLogout: logout);
        }

        return FutureBuilder<Map<String, dynamic>?>(
          future: getUserData(user.uid),
          builder: (context, userSnapshot) {
            if (userSnapshot.connectionState == ConnectionState.waiting) {
              return const LoadingScreen();
            }

            final data = userSnapshot.data;

            if (data == null) {
              return MissingProfileScreen(
                user: user,
                onCreateProfile: createMissingUserProfile,
                onLogout: logout,
              );
            }

            final role = data['role']?.toString() ?? 'student';

            if (role == 'admin') {
              return const AdminMainScreen();
            }

            return const StudentMainScreen();
          },
        );
      },
    );
  }
}

class LoadingScreen extends StatelessWidget {
  const LoadingScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      backgroundColor: Color(0xFFF2F5FF),
      body: Center(child: CircularProgressIndicator()),
    );
  }
}

class InvalidEmailScreen extends StatelessWidget {
  final String email;
  final Future<void> Function() onLogout;

  const InvalidEmailScreen({
    super.key,
    required this.email,
    required this.onLogout,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF2F5FF),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(28),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.email_outlined,
                  size: 70,
                  color: Color(0xFF7257F5),
                ),
                const SizedBox(height: 18),
                const Text(
                  'Invalid Email Domain',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 24, fontWeight: FontWeight.w900),
                ),
                const SizedBox(height: 12),
                Text(
                  '$email is not allowed.\n\nPlease use your @graduate.utm.my email.',
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Color(0xFF6B7280), height: 1.5),
                ),
                const SizedBox(height: 24),
                SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: ElevatedButton(
                    onPressed: () async {
                      await onLogout();
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF7257F5),
                      foregroundColor: Colors.white,
                    ),
                    child: const Text('Back to Login'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class MissingProfileScreen extends StatelessWidget {
  final User user;
  final Future<void> Function(User user) onCreateProfile;
  final Future<void> Function() onLogout;

  const MissingProfileScreen({
    super.key,
    required this.user,
    required this.onCreateProfile,
    required this.onLogout,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF2F5FF),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(28),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.person_search_rounded,
                  size: 70,
                  color: Color(0xFF7257F5),
                ),
                const SizedBox(height: 18),
                const Text(
                  'Profile Not Found',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 24, fontWeight: FontWeight.w900),
                ),
                const SizedBox(height: 12),
                const Text(
                  'Your login account exists, but your user profile was not found in Firestore.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Color(0xFF6B7280), height: 1.5),
                ),
                const SizedBox(height: 24),
                SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: ElevatedButton(
                    onPressed: () async {
                      await onCreateProfile(user);
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF7257F5),
                      foregroundColor: Colors.white,
                    ),
                    child: const Text('Create Profile Automatically'),
                  ),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: OutlinedButton(
                    onPressed: () async {
                      await onLogout();
                    },
                    child: const Text('Back to Login'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
