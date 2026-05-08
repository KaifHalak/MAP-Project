import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

class GroupDetailPage extends StatelessWidget {
  final String groupId;
  final String groupName;
  final String groupDescription;
  final String groupCategory;
  final int memberCount;
  final String createdBy;
  final Timestamp? createdAt;

  const GroupDetailPage({
    super.key,
    required this.groupId,
    required this.groupName,
    required this.groupDescription,
    required this.groupCategory,
    required this.memberCount,
    required this.createdBy,
    required this.createdAt,
  });

  String _formatDate(Timestamp? timestamp) {
    if (timestamp == null) return 'Unknown';

    final date = timestamp.toDate();

    return '${date.day.toString().padLeft(2, '0')} / '
        '${date.month.toString().padLeft(2, '0')} / '
        '${date.year}';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F6FC),
      appBar: AppBar(
        elevation: 0,
        backgroundColor: const Color(0xFFF5F6FC),
        iconTheme: const IconThemeData(color: Color(0xFF111827)),
      ),

      body: FutureBuilder<DocumentSnapshot<Map<String, dynamic>>>(
        future: FirebaseFirestore.instance
            .collection('users')
            .doc(createdBy)
            .get(),
        builder: (context, adminSnapshot) {
          final adminName =
              adminSnapshot.data?.data()?['name']?.toString() ?? 'Admin';

          return SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                /// HEADER
                const Text(
                  'Group Details',
                  style: TextStyle(color: Color(0xFF6B7280), fontSize: 16),
                ),

                const SizedBox(height: 8),

                Text(
                  groupName,
                  style: const TextStyle(
                    fontSize: 36,
                    fontWeight: FontWeight.w900,
                    color: Color(0xFF111827),
                  ),
                ),

                const SizedBox(height: 30),

                /// MAIN CARD
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(22),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(30),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.04),
                        blurRadius: 18,
                        offset: const Offset(0, 8),
                      ),
                    ],
                  ),

                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      /// CATEGORY CHIP
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF1EEFF),
                          borderRadius: BorderRadius.circular(30),
                        ),
                        child: Text(
                          groupCategory,
                          style: const TextStyle(
                            color: Color(0xFF7257F5),
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),

                      const SizedBox(height: 24),

                      /// GROUP NAME
                      Text(
                        groupName,
                        style: const TextStyle(
                          fontSize: 30,
                          fontWeight: FontWeight.w900,
                          color: Color(0xFF111827),
                        ),
                      ),

                      const SizedBox(height: 16),

                      /// MEMBERS
                      Text(
                        '$memberCount members',
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF6B7280),
                        ),
                      ),

                      const SizedBox(height: 24),

                      /// DESCRIPTION
                      Text(
                        groupDescription,
                        style: const TextStyle(
                          fontSize: 17,
                          height: 1.7,
                          color: Color(0xFF6B7280),
                        ),
                      ),

                      const SizedBox(height: 30),

                      /// DETAILS BOX
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(18),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF9FAFB),
                          borderRadius: BorderRadius.circular(22),
                        ),
                        child: Column(
                          children: [
                            _detailRow(
                              Icons.admin_panel_settings_rounded,
                              'Admin',
                              adminName,
                            ),

                            const SizedBox(height: 18),

                            _detailRow(
                              Icons.calendar_month_rounded,
                              'Created',
                              _formatDate(createdAt),
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(height: 30),

                      const SizedBox(height: 20),

                      if (adminSnapshot.connectionState ==
                          ConnectionState.waiting)
                        const Center(child: CircularProgressIndicator()),

                      if (adminSnapshot.hasError)
                        const Center(
                          child: Text(
                            'Unable to load admin details',
                            style: TextStyle(color: Colors.red),
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _detailRow(IconData icon, String title, String value) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: const Color(0xFFEDE9FE),
            borderRadius: BorderRadius.circular(14),
          ),
          child: Icon(icon, color: const Color(0xFF7257F5), size: 22),
        ),

        const SizedBox(width: 14),

        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF6B7280),
                ),
              ),

              const SizedBox(height: 4),

              Text(
                value,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFF111827),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
