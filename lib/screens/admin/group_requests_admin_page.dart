import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

class GroupRequestsAdminPage extends StatelessWidget {
  const GroupRequestsAdminPage({super.key});

  static const Color primary = Color(0xFF7257F5);
  static const Color background = Color(0xFFF2F5FF);
  static const Color darkText = Color(0xFF111827);
  static const Color greyText = Color(0xFF6B7280);
  static const Color danger = Color(0xFFEF4444);
  static const Color success = Color(0xFF10B981);

  String safeText(dynamic value, String fallback) {
    final text = value?.toString().trim() ?? '';
    return text.isEmpty ? fallback : text;
  }

  String formatDate(dynamic value) {
    if (value is Timestamp) {
      final date = value.toDate();
      return '${date.day.toString().padLeft(2, '0')} / '
          '${date.month.toString().padLeft(2, '0')} / '
          '${date.year}';
    }

    return 'Unknown';
  }

  Future<void> approveRequest(
    BuildContext context,
    QueryDocumentSnapshot<Map<String, dynamic>> request,
  ) async {
    final admin = FirebaseAuth.instance.currentUser;

    if (admin == null) {
      showMessage(context, 'Please login first.');
      return;
    }

    final data = request.data();
    final firestore = FirebaseFirestore.instance;
    final batch = firestore.batch();
    final requestedBy = safeText(data['requestedBy'], '');
    final adminDoc = await firestore.collection('users').doc(admin.uid).get();
    final adminData = adminDoc.data() ?? {};
    final adminEmail = admin.email ?? safeText(adminData['email'], 'Unknown');

    final groupRef = firestore.collection('groups').doc();
    final requestRef = firestore.collection('groupRequests').doc(request.id);
    final requesterRef = firestore.collection('users').doc(requestedBy);

    batch.set(groupRef, {
      'name': safeText(data['name'], 'Unnamed Group'),
      'description': safeText(data['description'], 'No description available.'),
      'category': safeText(data['category'], 'General'),
      'createdBy': requestedBy,
      'adminId': requestedBy,
      'status': 'approved',
      'members': requestedBy.isEmpty ? [] : [requestedBy],
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    });

    if (requestedBy.isNotEmpty) {
      batch.update(requesterRef, {
        'joinedGroups': FieldValue.arrayUnion([groupRef.id]),
        'updatedAt': FieldValue.serverTimestamp(),
      });
    }

    batch.update(requestRef, {
      'status': 'approved',
      'rejectionReason': '',
      'reviewedAt': FieldValue.serverTimestamp(),
      'reviewedBy': admin.uid,
      'reviewedByName': safeText(adminData['name'], 'Unknown'),
      'reviewedByEmail': adminEmail,
      'updatedAt': FieldValue.serverTimestamp(),
    });

    await batch.commit();

    if (!context.mounted) return;
    showMessage(context, 'Group request approved.');
  }

  Future<void> rejectRequest(
    BuildContext context,
    QueryDocumentSnapshot<Map<String, dynamic>> request,
  ) async {
    final admin = FirebaseAuth.instance.currentUser;

    if (admin == null) {
      showMessage(context, 'Please login first.');
      return;
    }

    final reason = await askRejectionReason(context);

    if (reason == null) return;

    final adminDoc = await FirebaseFirestore.instance
        .collection('users')
        .doc(admin.uid)
        .get();
    final adminData = adminDoc.data() ?? {};
    final adminEmail = admin.email ?? safeText(adminData['email'], 'Unknown');

    await FirebaseFirestore.instance
        .collection('groupRequests')
        .doc(request.id)
        .update({
          'status': 'rejected',
          'rejectionReason': reason,
          'reviewedAt': FieldValue.serverTimestamp(),
          'reviewedBy': admin.uid,
          'reviewedByName': safeText(adminData['name'], 'Unknown'),
          'reviewedByEmail': adminEmail,
          'updatedAt': FieldValue.serverTimestamp(),
        });

    if (!context.mounted) return;
    showMessage(context, 'Group request rejected.');
  }

  Future<String?> askRejectionReason(BuildContext context) async {
    final controller = TextEditingController();

    final reason = await showDialog<String>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(22),
          ),
          title: const Text(
            'Reject Request',
            style: TextStyle(fontWeight: FontWeight.w900),
          ),
          content: TextField(
            controller: controller,
            maxLines: 4,
            decoration: const InputDecoration(
              labelText: 'Reason',
              hintText: 'Explain why this request is rejected',
            ),
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext);
              },
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () {
                final text = controller.text.trim();

                if (text.isEmpty) return;

                Navigator.pop(dialogContext, text);
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: danger,
                foregroundColor: Colors.white,
              ),
              child: const Text('Reject'),
            ),
          ],
        );
      },
    );

    controller.dispose();
    return reason;
  }

  void showRequestDetails(
    BuildContext context,
    QueryDocumentSnapshot<Map<String, dynamic>> request,
  ) {
    final data = request.data();
    final pageContext = context;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (sheetContext) {
        return SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(22),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 52,
                    height: 5,
                    decoration: BoxDecoration(
                      color: Colors.grey.shade300,
                      borderRadius: BorderRadius.circular(20),
                    ),
                  ),
                ),
                const SizedBox(height: 24),
                const Text(
                  'Request Details',
                  style: TextStyle(
                    color: darkText,
                    fontSize: 28,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 20),
                detailBox(Icons.groups_rounded, 'Group Name', data['name']),
                detailBox(Icons.category_rounded, 'Category', data['category']),
                detailBox(
                  Icons.email_outlined,
                  'Requested By',
                  data['requestedByEmail'],
                ),
                detailBox(
                  Icons.calendar_today_rounded,
                  'Submitted',
                  formatDate(data['createdAt']),
                ),
                const SizedBox(height: 10),
                const Text(
                  'Description',
                  style: TextStyle(
                    color: darkText,
                    fontSize: 18,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  safeText(data['description'], 'No description available.'),
                  style: const TextStyle(
                    color: greyText,
                    fontSize: 16,
                    height: 1.6,
                  ),
                ),
                const SizedBox(height: 26),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () async {
                          Navigator.pop(sheetContext);
                          await rejectRequest(pageContext, request);
                        },
                        icon: const Icon(Icons.close_rounded),
                        label: const Text('Reject'),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: danger,
                          side: const BorderSide(color: danger),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: () async {
                          Navigator.pop(sheetContext);
                          await approveRequest(pageContext, request);
                        },
                        icon: const Icon(Icons.check_rounded),
                        label: const Text('Approve'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: success,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget detailBox(IconData icon, String title, dynamic value) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFF9FAFB),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        children: [
          Container(
            height: 44,
            width: 44,
            decoration: BoxDecoration(
              color: primary.withValues(alpha: 0.10),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(icon, color: primary),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    color: greyText,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  safeText(value, 'Unknown'),
                  style: const TextStyle(
                    color: darkText,
                    fontSize: 16,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void showMessage(BuildContext context, String message) {
    if (!context.mounted) return;

    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      color: background,
      child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: FirebaseFirestore.instance
            .collection('groupRequests')
            .where('status', isEqualTo: 'pending')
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
                  'Error loading requests:\n${snapshot.error}',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: danger,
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

          if (requests.isEmpty) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.assignment_turned_in_rounded,
                      size: 58,
                      color: primary,
                    ),
                    SizedBox(height: 16),
                    Text(
                      'No Pending Requests',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: darkText,
                        fontSize: 24,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    SizedBox(height: 8),
                    Text(
                      'New group requests will appear here.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: greyText, height: 1.5),
                    ),
                  ],
                ),
              ),
            );
          }

          return ListView.separated(
            padding: const EdgeInsets.fromLTRB(18, 18, 18, 28),
            itemCount: requests.length,
            separatorBuilder: (context, index) {
              return const SizedBox(height: 14);
            },
            itemBuilder: (context, index) {
              final request = requests[index];
              final data = request.data();

              return Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(24),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.04),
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
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 7,
                          ),
                          decoration: BoxDecoration(
                            color: primary.withValues(alpha: 0.10),
                            borderRadius: BorderRadius.circular(18),
                          ),
                          child: Text(
                            safeText(data['category'], 'General'),
                            style: const TextStyle(
                              color: primary,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ),
                        const Spacer(),
                        const Icon(Icons.schedule_rounded, color: greyText),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Text(
                      safeText(data['name'], 'Unnamed Group'),
                      style: const TextStyle(
                        color: darkText,
                        fontSize: 23,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      safeText(data['requestedByEmail'], 'No email'),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: greyText,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Submitted on ${formatDate(data['createdAt'])}',
                      style: const TextStyle(color: greyText),
                    ),
                    const SizedBox(height: 18),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            onPressed: () {
                              showRequestDetails(context, request);
                            },
                            style: OutlinedButton.styleFrom(
                              foregroundColor: primary,
                              side: const BorderSide(color: primary),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(16),
                              ),
                            ),
                            child: const Text('Details'),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: OutlinedButton(
                            onPressed: () {
                              rejectRequest(context, request);
                            },
                            style: OutlinedButton.styleFrom(
                              foregroundColor: danger,
                              side: const BorderSide(color: danger),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(16),
                              ),
                            ),
                            child: const Text('Reject'),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: ElevatedButton(
                            onPressed: () {
                              approveRequest(context, request);
                            },
                            style: ElevatedButton.styleFrom(
                              backgroundColor: success,
                              foregroundColor: Colors.white,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(16),
                              ),
                            ),
                            child: const Text('Approve'),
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
