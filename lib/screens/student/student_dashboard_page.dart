import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

class StudentDashboardPage extends StatelessWidget {
  const StudentDashboardPage({super.key});

  static const Color primaryPurple = Color(0xFF6C63FF);
  static const Color softPurple = Color(0xFF8A63FF);
  static const Color softBlue = Color(0xFF2FA7F9);
  static const Color pageBg = Color(0xFFF5F7FF);
  static const Color darkText = Color(0xFF111827);
  static const Color lightText = Color(0xFF6B7280);

  List<String> safeStringList(dynamic value) {
    if (value is List) {
      return value.map((item) => item.toString()).where((item) {
        return item.trim().isNotEmpty;
      }).toList();
    }

    return [];
  }

  String safeText(dynamic value, String fallback) {
    final text = value?.toString().trim() ?? '';
    return text.isEmpty ? fallback : text;
  }

  String getInitial(String name, String email) {
    if (name.trim().isNotEmpty) {
      return name.trim()[0].toUpperCase();
    }

    if (email.trim().isNotEmpty) {
      return email.trim()[0].toUpperCase();
    }

    return 'S';
  }

  String formatEventDate(dynamic value) {
    if (value is Timestamp) {
      final dateTime = value.toDate();

      final day = dateTime.day.toString().padLeft(2, '0');
      final month = dateTime.month.toString().padLeft(2, '0');
      final hour = dateTime.hour.toString().padLeft(2, '0');
      final minute = dateTime.minute.toString().padLeft(2, '0');

      return '$day/$month/${dateTime.year} • $hour:$minute';
    }

    return 'Date not set';
  }

  @override
  Widget build(BuildContext context) {
    final authUser = FirebaseAuth.instance.currentUser;

    if (authUser == null) {
      return const Scaffold(
        backgroundColor: pageBg,
        body: Center(child: Text('No user logged in')),
      );
    }

    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance
          .collection('users')
          .doc(authUser.uid)
          .snapshots(),
      builder: (context, userSnapshot) {
        if (userSnapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            backgroundColor: pageBg,
            body: Center(child: CircularProgressIndicator()),
          );
        }

        String name = 'Student';
        String email = authUser.email ?? '';

        List<String> userJoinedGroups = [];
        List<String> userJoinedEvents = [];

        if (userSnapshot.hasData && userSnapshot.data!.exists) {
          final data = userSnapshot.data!.data() ?? {};

          name = safeText(data['name'], 'Student');
          email = safeText(data['email'], authUser.email ?? '');

          userJoinedGroups = safeStringList(data['joinedGroups']);

          userJoinedEvents = safeStringList(data['joinedEvents']);
        }

        final initial = getInitial(name, email);

        return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
          stream: FirebaseFirestore.instance.collection('groups').snapshots(),
          builder: (context, groupSnapshot) {
            final groupDocs = groupSnapshot.data?.docs ?? [];

            final joinedGroupDocs = groupDocs.where((doc) {
              final data = doc.data();
              final members = safeStringList(data['members']);

              return userJoinedGroups.contains(doc.id) ||
                  members.contains(authUser.uid);
            }).toList();

            final createdGroupDocs = groupDocs.where((doc) {
              final data = doc.data();
              final createdBy = safeText(data['createdBy'], '');

              return createdBy == authUser.uid;
            }).toList();

            return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
              stream: FirebaseFirestore.instance
                  .collection('events')
                  .snapshots(),
              builder: (context, eventSnapshot) {
                final eventDocs = eventSnapshot.data?.docs ?? [];

                final joinedEventDocs = eventDocs.where((doc) {
                  final data = doc.data();
                  final attendees = safeStringList(data['attendees']);

                  return userJoinedEvents.contains(doc.id) ||
                      attendees.contains(authUser.uid);
                }).toList();

                return Scaffold(
                  backgroundColor: pageBg,
                  body: SafeArea(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.fromLTRB(20, 18, 20, 120),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _buildTopHeader(initial),
                          const SizedBox(height: 22),
                          _buildHeroCard(name),
                          const SizedBox(height: 18),

                          Row(
                            children: [
                              Expanded(
                                child: _StatCard(
                                  title: 'Joined Groups',
                                  value: joinedGroupDocs.length.toString(),
                                ),
                              ),
                              const SizedBox(width: 14),
                              Expanded(
                                child: _StatCard(
                                  title: 'Upcoming',
                                  value: joinedEventDocs.length.toString(),
                                ),
                              ),
                            ],
                          ),

                          const SizedBox(height: 26),

                          const Text(
                            'My Groups',
                            style: TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.w800,
                              color: darkText,
                            ),
                          ),

                          const SizedBox(height: 14),

                          if (createdGroupDocs.isEmpty)
                            _buildEmptyCard(
                              title: 'You have not created any group yet',
                              subtitle:
                                  'Approved group requests will appear here.',
                              icon: Icons.groups_rounded,
                            )
                          else
                            Column(
                              children: createdGroupDocs.map((doc) {
                                final data = doc.data();

                                final groupName = safeText(
                                  data['name'],
                                  'Unnamed Group',
                                );
                                final category = safeText(
                                  data['category'],
                                  'General',
                                );
                                final description = safeText(
                                  data['description'],
                                  'No description available.',
                                );

                                return Padding(
                                  padding: const EdgeInsets.only(bottom: 12),
                                  child: _JoinedGroupCard(
                                    groupName: groupName,
                                    category: category,
                                    description: description,
                                  ),
                                );
                              }).toList(),
                            ),

                          const SizedBox(height: 22),

                          const Text(
                            'Upcoming Activities',
                            style: TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.w800,
                              color: darkText,
                            ),
                          ),

                          const SizedBox(height: 14),

                          if (joinedEventDocs.isEmpty)
                            _buildEmptyCard(
                              title: 'No upcoming activities',
                              subtitle:
                                  'Registered events and activities will appear here.',
                              icon: Icons.event_note_rounded,
                            )
                          else
                            Column(
                              children: joinedEventDocs.map((doc) {
                                final data = doc.data();

                                final title = safeText(
                                  data['title'],
                                  'Untitled Activity',
                                );
                                final groupName = safeText(
                                  data['groupName'],
                                  'General',
                                );
                                final location = safeText(
                                  data['location'],
                                  'No location',
                                );
                                final date = formatEventDate(
                                  data['eventDateTime'],
                                );

                                return Padding(
                                  padding: const EdgeInsets.only(bottom: 12),
                                  child: _JoinedActivityCard(
                                    title: title,
                                    groupName: groupName,
                                    location: location,
                                    date: date,
                                  ),
                                );
                              }).toList(),
                            ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            );
          },
        );
      },
    );
  }

  Widget _buildTopHeader(String initial) {
    return Row(
      children: [
        const Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Welcome back',
                style: TextStyle(
                  fontSize: 15,
                  color: lightText,
                  fontWeight: FontWeight.w500,
                ),
              ),
              SizedBox(height: 4),
              Text(
                'Dashboard',
                style: TextStyle(
                  fontSize: 34,
                  fontWeight: FontWeight.w900,
                  color: darkText,
                ),
              ),
            ],
          ),
        ),
        Container(
          height: 56,
          width: 56,
          decoration: const BoxDecoration(
            color: Colors.white,
            shape: BoxShape.circle,
          ),
          alignment: Alignment.center,
          child: Text(
            initial,
            style: const TextStyle(
              color: primaryPurple,
              fontWeight: FontWeight.w800,
              fontSize: 24,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildHeroCard(String name) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(30),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [primaryPurple, softPurple, softBlue],
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Your campus in one place',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 15,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  'Hi, $name 👋',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 28,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 14),
                const Text(
                  'Track your groups,\nactivities, and\nparticipation.',
                  style: TextStyle(
                    color: Colors.white,
                    height: 1.35,
                    fontSize: 18,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 16),
          Container(
            width: 122,
            padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 12),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.18),
              borderRadius: BorderRadius.circular(24),
            ),
            child: const Center(
              child: Text(
                'View\nGroups',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  height: 1.35,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyCard({
    required String title,
    required String subtitle,
    required IconData icon,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(26),
        border: Border.all(color: const Color(0xFFE9ECF5)),
      ),
      child: Row(
        children: [
          Container(
            height: 52,
            width: 52,
            decoration: BoxDecoration(
              color: const Color(0xFFF1F4FF),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Icon(icon, color: primaryPurple, size: 28),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: darkText,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  subtitle,
                  style: const TextStyle(
                    fontSize: 14,
                    color: lightText,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  final String title;
  final String value;

  const _StatCard({required this.title, required this.value});

  static const Color darkText = Color(0xFF111827);
  static const Color lightText = Color(0xFF6B7280);

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 22),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(26),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              fontSize: 14,
              color: lightText,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 22),
          Text(
            value,
            style: const TextStyle(
              fontSize: 34,
              fontWeight: FontWeight.w900,
              color: darkText,
            ),
          ),
        ],
      ),
    );
  }
}

class _JoinedGroupCard extends StatelessWidget {
  final String groupName;
  final String category;
  final String description;

  const _JoinedGroupCard({
    required this.groupName,
    required this.category,
    required this.description,
  });

  static const Color primaryPurple = Color(0xFF6C63FF);
  static const Color darkText = Color(0xFF111827);
  static const Color lightText = Color(0xFF6B7280);

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(26),
        border: Border.all(color: const Color(0xFFE9ECF5)),
      ),
      child: Row(
        children: [
          Container(
            height: 52,
            width: 52,
            decoration: BoxDecoration(
              color: const Color(0xFFF1F4FF),
              borderRadius: BorderRadius.circular(16),
            ),
            child: const Icon(
              Icons.groups_rounded,
              color: primaryPurple,
              size: 28,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  groupName,
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w900,
                    color: darkText,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  category,
                  style: const TextStyle(
                    color: primaryPurple,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  description,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 14,
                    color: lightText,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _JoinedActivityCard extends StatelessWidget {
  final String title;
  final String groupName;
  final String location;
  final String date;

  const _JoinedActivityCard({
    required this.title,
    required this.groupName,
    required this.location,
    required this.date,
  });

  static const Color primaryPurple = Color(0xFF6C63FF);
  static const Color darkText = Color(0xFF111827);
  static const Color lightText = Color(0xFF6B7280);

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(26),
        border: Border.all(color: const Color(0xFFE9ECF5)),
      ),
      child: Row(
        children: [
          Container(
            height: 52,
            width: 52,
            decoration: BoxDecoration(
              color: const Color(0xFFF1F4FF),
              borderRadius: BorderRadius.circular(16),
            ),
            child: const Icon(
              Icons.event_rounded,
              color: primaryPurple,
              size: 28,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w900,
                    color: darkText,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  groupName,
                  style: const TextStyle(
                    color: primaryPurple,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  '$date • $location',
                  style: const TextStyle(
                    fontSize: 14,
                    color: lightText,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
