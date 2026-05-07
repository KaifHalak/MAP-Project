import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

class UsersPage extends StatelessWidget {
  const UsersPage({super.key});

  static const Color primary = Color(0xFF7257F5);
  static const Color background = Color(0xFFF2F5FF);
  static const Color darkText = Color(0xFF111827);
  static const Color greyText = Color(0xFF6B7280);

  Future<void> makeAdmin(BuildContext context, String userId) async {
    await FirebaseFirestore.instance.collection('users').doc(userId).update({
      'role': 'admin',
      'status': 'approved',
      'approved': true,
      'updatedAt': FieldValue.serverTimestamp(),
    });

    if (!context.mounted) return;

    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('User changed to admin')));
  }

  Future<void> makeStudent(BuildContext context, String userId) async {
    await FirebaseFirestore.instance.collection('users').doc(userId).update({
      'role': 'student',
      'status': 'approved',
      'approved': true,
      'updatedAt': FieldValue.serverTimestamp(),
    });

    if (!context.mounted) return;

    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('User changed to student')));
  }

  Color roleColor(String role) {
    if (role == 'admin') {
      return primary;
    }

    return Colors.blueGrey;
  }

  IconData roleIcon(String role) {
    if (role == 'admin') {
      return Icons.admin_panel_settings_rounded;
    }

    return Icons.person_rounded;
  }

  String getInitial(String name, String email) {
    if (name.trim().isNotEmpty) {
      return name.trim()[0].toUpperCase();
    }

    if (email.trim().isNotEmpty) {
      return email.trim()[0].toUpperCase();
    }

    return 'U';
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      color: background,
      child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: FirebaseFirestore.instance
            .collection('users')
            .orderBy('createdAt', descending: true)
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  'Error loading users:\n${snapshot.error}',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: Colors.red,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            );
          }

          final users = snapshot.data?.docs ?? [];

          if (users.isEmpty) {
            return const Center(
              child: Text(
                'No users found',
                style: TextStyle(
                  fontSize: 16,
                  color: greyText,
                  fontWeight: FontWeight.w600,
                ),
              ),
            );
          }

          return ListView.separated(
            padding: const EdgeInsets.fromLTRB(18, 18, 18, 28),
            itemCount: users.length,
            separatorBuilder: (context, index) {
              return const SizedBox(height: 14);
            },
            itemBuilder: (context, index) {
              final doc = users[index];
              final data = doc.data();

              final name = data['name']?.toString() ?? 'No name';
              final email = data['email']?.toString() ?? 'No email';
              final role = data['role']?.toString() ?? 'student';
              final status = data['status']?.toString() ?? 'approved';
              final approved = data['approved'] == true;

              final joinedGroups = data['joinedGroups'];
              final joinedEvents = data['joinedEvents'];

              final groupCount = joinedGroups is List ? joinedGroups.length : 0;
              final eventCount = joinedEvents is List ? joinedEvents.length : 0;

              final initial = getInitial(name, email);

              return Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(24),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.05),
                      blurRadius: 14,
                      offset: const Offset(0, 6),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        CircleAvatar(
                          radius: 30,
                          backgroundColor: const Color(0xFFEFF3FF),
                          child: Text(
                            initial,
                            style: const TextStyle(
                              color: primary,
                              fontSize: 22,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ),

                        const SizedBox(width: 14),

                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                name,
                                style: const TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.w900,
                                  color: darkText,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                email,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: greyText,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ],
                          ),
                        ),

                        Container(
                          height: 42,
                          width: 42,
                          decoration: BoxDecoration(
                            color: roleColor(role).withValues(alpha: 0.10),
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Icon(roleIcon(role), color: roleColor(role)),
                        ),
                      ],
                    ),

                    const SizedBox(height: 16),

                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        Chip(
                          label: Text('Role: $role'),
                          labelStyle: TextStyle(
                            color: roleColor(role),
                            fontWeight: FontWeight.w800,
                          ),
                          backgroundColor: roleColor(
                            role,
                          ).withValues(alpha: 0.10),
                        ),
                        Chip(
                          label: Text('Status: $status'),
                          labelStyle: TextStyle(
                            color: approved ? Colors.green : Colors.orange,
                            fontWeight: FontWeight.w800,
                          ),
                          backgroundColor: approved
                              ? Colors.green.withValues(alpha: 0.10)
                              : Colors.orange.withValues(alpha: 0.10),
                        ),
                      ],
                    ),

                    const SizedBox(height: 14),

                    Row(
                      children: [
                        Expanded(
                          child: _SmallInfoBox(
                            title: 'Groups',
                            value: groupCount.toString(),
                            icon: Icons.groups_rounded,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: _SmallInfoBox(
                            title: 'Activities',
                            value: eventCount.toString(),
                            icon: Icons.event_rounded,
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 16),

                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        if (role != 'admin')
                          ElevatedButton.icon(
                            onPressed: () {
                              makeAdmin(context, doc.id);
                            },
                            icon: const Icon(
                              Icons.admin_panel_settings_rounded,
                            ),
                            label: const Text('Make Admin'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: primary,
                              foregroundColor: Colors.white,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                            ),
                          ),

                        if (role != 'student')
                          OutlinedButton.icon(
                            onPressed: () {
                              makeStudent(context, doc.id);
                            },
                            icon: const Icon(Icons.person_rounded),
                            label: const Text('Make Student'),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: primary,
                              side: const BorderSide(color: primary),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              );
            },
          );
        },
      ),
    );
  }
}

class _SmallInfoBox extends StatelessWidget {
  final String title;
  final String value;
  final IconData icon;

  const _SmallInfoBox({
    required this.title,
    required this.value,
    required this.icon,
  });

  static const Color primary = Color(0xFF7257F5);
  static const Color darkText = Color(0xFF111827);
  static const Color greyText = Color(0xFF6B7280);

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFF7F8FF),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        children: [
          Icon(icon, color: primary, size: 22),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              title,
              style: const TextStyle(
                color: greyText,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          Text(
            value,
            style: const TextStyle(
              color: darkText,
              fontWeight: FontWeight.w900,
              fontSize: 18,
            ),
          ),
        ],
      ),
    );
  }
}
