import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

class GroupRequestsPage extends StatefulWidget {
  const GroupRequestsPage({super.key});

  @override
  State<GroupRequestsPage> createState() => _GroupRequestsPageState();
}

class _GroupRequestsPageState extends State<GroupRequestsPage> {
  static const Color primary = Color(0xFF7257F5);
  static const Color background = Color(0xFFF5F6FC);
  static const Color darkText = Color(0xFF111827);
  static const Color greyText = Color(0xFF6B7280);

  static const Color successColor = Color(0xFF10B981);
  static const Color warningColor = Color(0xFFF59E0B);
  static const Color dangerColor = Color(0xFFEF4444);

  String _getStatusText(String status) {
    switch (status.toLowerCase()) {
      case 'approved':
        return 'Approved';

      case 'rejected':
        return 'Rejected';

      default:
        return 'Pending';
    }
  }

  Color _getStatusColor(String status) {
    switch (status.toLowerCase()) {
      case 'approved':
        return successColor;

      case 'rejected':
        return dangerColor;

      default:
        return warningColor;
    }
  }

  IconData _getStatusIcon(String status) {
    switch (status.toLowerCase()) {
      case 'approved':
        return Icons.check_circle_rounded;

      case 'rejected':
        return Icons.cancel_rounded;

      default:
        return Icons.schedule_rounded;
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      return const Scaffold(body: Center(child: Text('Please login first.')));
    }

    return Scaffold(
      backgroundColor: background,

      appBar: AppBar(
        elevation: 0,
        backgroundColor: background,
        iconTheme: const IconThemeData(color: darkText),

        title: const Text(
          'My Requests',
          style: TextStyle(color: darkText, fontWeight: FontWeight.w900),
        ),
      ),

      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: FirebaseFirestore.instance
            .collection('groupRequests')
            .where('requestedBy', isEqualTo: user.uid)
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
                  'Error loading requests',
                  style: TextStyle(
                    color: dangerColor,
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            );
          }

          final requests = [...snapshot.data?.docs ?? []];

          requests.sort((a, b) {
            final aTime = a.data()['createdAt'];
            final bTime = b.data()['createdAt'];

            if (aTime is Timestamp && bTime is Timestamp) {
              return bTime.compareTo(aTime);
            }

            return 0;
          });

          /// EMPTY STATE
          if (requests.isEmpty) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),

                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,

                  children: [
                    Container(
                      padding: const EdgeInsets.all(24),

                      decoration: BoxDecoration(
                        color: Colors.white,
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.04),
                            blurRadius: 18,
                          ),
                        ],
                      ),

                      child: Icon(
                        Icons.inbox_rounded,
                        size: 48,
                        color: greyText.withValues(alpha: 0.5),
                      ),
                    ),

                    const SizedBox(height: 24),

                    const Text(
                      'No Requests Yet',
                      style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.w900,
                        color: darkText,
                      ),
                    ),

                    const SizedBox(height: 10),

                    const Text(
                      'Your submitted group requests will appear here.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 16,
                        color: greyText,
                        height: 1.6,
                      ),
                    ),
                  ],
                ),
              ),
            );
          }

          return SingleChildScrollView(
            padding: const EdgeInsets.all(20),

            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,

              children: [
                /// HEADER
                const Text(
                  'Discover communities',
                  style: TextStyle(color: greyText, fontSize: 16),
                ),

                const SizedBox(height: 8),

                const Text(
                  'My Group Requests',
                  style: TextStyle(
                    fontSize: 34,
                    fontWeight: FontWeight.w900,
                    color: darkText,
                  ),
                ),

                const SizedBox(height: 14),

                const Text(
                  'Track the status of your submitted group requests.',
                  style: TextStyle(fontSize: 16, color: greyText, height: 1.6),
                ),

                const SizedBox(height: 30),

                /// REQUESTS LIST
                ...requests.map((request) {
                  final data = request.data();

                  final groupName = data['name']?.toString() ?? 'Unnamed Group';

                  final status = data['status']?.toString() ?? 'pending';

                  final rejectionReason =
                      data['rejectionReason']?.toString() ?? '';

                  final createdAt = data['createdAt'] as Timestamp?;

                  final createdDate = createdAt != null
                      ? _formatDate(createdAt)
                      : 'Unknown';

                  return _buildRequestCard(
                    context: context,
                    groupName: groupName,
                    status: status,
                    createdDate: createdDate,
                    rejectionReason: rejectionReason,
                    requestData: data,
                  );
                }),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildRequestCard({
    required BuildContext context,
    required String groupName,
    required String status,
    required String createdDate,
    required String rejectionReason,
    required Map<String, dynamic> requestData,
  }) {
    return GestureDetector(
      onTap: () => _showRequestDetails(context, requestData),

      child: Container(
        margin: const EdgeInsets.only(bottom: 18),

        padding: const EdgeInsets.all(22),

        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(28),

          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.04),
              blurRadius: 18,
              offset: const Offset(0, 8),
            ),
          ],
        ),

        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,

          children: [
            /// STATUS CHIP
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),

              decoration: BoxDecoration(
                color: _getStatusColor(status).withValues(alpha: 0.1),

                borderRadius: BorderRadius.circular(30),
              ),

              child: Row(
                mainAxisSize: MainAxisSize.min,

                children: [
                  Icon(
                    _getStatusIcon(status),
                    size: 16,
                    color: _getStatusColor(status),
                  ),

                  const SizedBox(width: 6),

                  Text(
                    _getStatusText(status),
                    style: TextStyle(
                      color: _getStatusColor(status),
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 22),

            /// TITLE
            Text(
              groupName,
              style: const TextStyle(
                fontSize: 26,
                fontWeight: FontWeight.w900,
                color: darkText,
              ),
            ),

            const SizedBox(height: 14),

            Text(
              'Submitted on $createdDate',
              style: const TextStyle(fontSize: 15, color: greyText),
            ),

            /// REJECTED BOX
            if (status.toLowerCase() == 'rejected') ...[
              const SizedBox(height: 20),

              Container(
                padding: const EdgeInsets.all(14),

                decoration: BoxDecoration(
                  color: dangerColor.withValues(alpha: 0.08),

                  borderRadius: BorderRadius.circular(18),
                ),

                child: Row(
                  children: [
                    const Icon(Icons.info_outline_rounded, color: dangerColor),

                    const SizedBox(width: 10),

                    Expanded(
                      child: Text(
                        'Tap to view rejection reason',
                        style: TextStyle(
                          color: dangerColor,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  void _showRequestDetails(
    BuildContext context,
    Map<String, dynamic> requestData,
  ) {
    final groupName = requestData['name']?.toString() ?? 'Unnamed Group';

    final category = requestData['category']?.toString() ?? 'General';

    final description = requestData['description']?.toString() ?? '';

    final rejectionReason = requestData['rejectionReason']?.toString() ?? '';

    final createdAt = requestData['createdAt'] as Timestamp?;
    final reviewedAt = requestData['reviewedAt'] as Timestamp?;
    final status = requestData['status']?.toString() ?? 'pending';
    final reviewedByName =
        requestData['reviewedByName']?.toString() ?? 'Unknown';
    final reviewedByEmail =
        requestData['reviewedByEmail']?.toString() ?? 'Unknown';
    final isReviewed = status.toLowerCase() != 'pending';

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,

      backgroundColor: Colors.white,

      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
      ),

      builder: (context) {
        return Padding(
          padding: const EdgeInsets.all(24),

          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,

              children: [
                Center(
                  child: Container(
                    width: 60,
                    height: 6,

                    decoration: BoxDecoration(
                      color: Colors.grey[300],
                      borderRadius: BorderRadius.circular(20),
                    ),
                  ),
                ),

                const SizedBox(height: 28),

                const Text(
                  'Request Details',
                  style: TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.w900,
                    color: darkText,
                  ),
                ),

                const SizedBox(height: 28),

                _detailBox(
                  icon: Icons.groups_rounded,
                  title: 'Group Name',
                  value: groupName,
                ),

                const SizedBox(height: 18),

                _detailBox(
                  icon: Icons.category_rounded,
                  title: 'Category',
                  value: category,
                ),

                const SizedBox(height: 18),

                _detailBox(
                  icon: Icons.calendar_today_rounded,
                  title: 'Submitted',
                  value: createdAt != null ? _formatDate(createdAt) : 'Unknown',
                ),

                if (isReviewed) ...[
                  const SizedBox(height: 18),
                  _detailBox(
                    icon: Icons.verified_user_rounded,
                    title: 'Reviewed By',
                    value: 'Name: $reviewedByName\n\nEmail: $reviewedByEmail',
                  ),
                  const SizedBox(height: 18),
                  _detailBox(
                    icon: Icons.check_circle_rounded,
                    title: 'Reviewed At',
                    value: reviewedAt != null
                        ? _formatDateTime(reviewedAt)
                        : 'Unknown',
                  ),
                ],

                if (status.toLowerCase() == 'rejected') ...[
                  const SizedBox(height: 24),

                  /// REASON BOX
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: dangerColor.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(24),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: const [
                            Icon(Icons.cancel_rounded, color: dangerColor),
                            SizedBox(width: 8),
                            Text(
                              'Rejection Reason',
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w900,
                                color: dangerColor,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        Text(
                          rejectionReason.isEmpty
                              ? 'No reason provided'
                              : rejectionReason,
                          style: const TextStyle(
                            fontSize: 15,
                            height: 1.7,
                            color: dangerColor,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],

                const SizedBox(height: 24),

                const Text(
                  'Your Description',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w900,
                    color: darkText,
                  ),
                ),

                const SizedBox(height: 10),

                Text(
                  description,
                  style: const TextStyle(
                    fontSize: 15,
                    color: greyText,
                    height: 1.8,
                  ),
                ),

                const SizedBox(height: 30),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _detailBox({
    required IconData icon,
    required String title,
    required String value,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),

      decoration: BoxDecoration(
        color: const Color(0xFFF9FAFB),
        borderRadius: BorderRadius.circular(22),
      ),

      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,

        children: [
          Container(
            padding: const EdgeInsets.all(12),

            decoration: BoxDecoration(
              color: primary.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(16),
            ),

            child: Icon(icon, color: primary),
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
                    color: greyText,
                  ),
                ),

                const SizedBox(height: 4),

                Text(
                  value,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: darkText,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  String _formatDate(Timestamp timestamp) {
    final date = timestamp.toDate();

    return '${date.day.toString().padLeft(2, '0')} / '
        '${date.month.toString().padLeft(2, '0')} / '
        '${date.year}';
  }

  String _formatDateTime(Timestamp timestamp) {
    final date = timestamp.toDate();
    final hour = date.hour.toString().padLeft(2, '0');
    final minute = date.minute.toString().padLeft(2, '0');

    return '${_formatDate(timestamp)} at $hour:$minute';
  }
}
