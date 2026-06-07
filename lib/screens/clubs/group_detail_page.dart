import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

class GroupDetailPage extends StatefulWidget {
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

  @override
  State<GroupDetailPage> createState() => _GroupDetailPageState();
}

class _GroupDetailPageState extends State<GroupDetailPage> {
  final memberSearchController = TextEditingController();
  String memberSearchText = '';

  static const Color primary = Color(0xFF7257F5);
  static const Color background = Color(0xFFF5F6FC);
  static const Color darkText = Color(0xFF111827);
  static const Color greyText = Color(0xFF6B7280);
  static const Color dangerColor = Color(0xFFEF4444);

  @override
  void dispose() {
    memberSearchController.dispose();
    super.dispose();
  }

  List<String> safeStringList(dynamic value) {
    if (value is List) {
      return value
          .map((item) => item.toString())
          .where((item) => item.trim().isNotEmpty)
          .toList();
    }

    return [];
  }

  String safeText(dynamic value, String fallback) {
    final text = value?.toString().trim() ?? '';
    return text.isEmpty ? fallback : text;
  }

  String _formatDate(Timestamp? timestamp) {
    if (timestamp == null) return 'Unknown';

    final date = timestamp.toDate();

    return '${date.day.toString().padLeft(2, '0')} / '
        '${date.month.toString().padLeft(2, '0')} / '
        '${date.year}';
  }

  Set<String> _memberIds(Map<String, dynamic> groupData) {
    final adminId = _adminId(groupData);

    return {
      if (adminId.isNotEmpty) adminId,
      ...safeStringList(groupData['members']),
    };
  }

  String _adminId(Map<String, dynamic> groupData) {
    return safeText(
      groupData['adminId'],
      safeText(groupData['createdBy'], widget.createdBy),
    );
  }

  void _applyMemberSearch() {
    setState(() {
      memberSearchText = memberSearchController.text.trim();
    });
  }

  void _showMessage(String message, {Color? color}) {
    if (!mounted) return;

    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message), backgroundColor: color));
  }

  Future<void> _joinGroup() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      _showMessage('Please login first.');
      return;
    }

    final firestore = FirebaseFirestore.instance;
    final groupRef = firestore.collection('groups').doc(widget.groupId);
    final userRef = firestore.collection('users').doc(user.uid);

    await groupRef.update({
      'members': FieldValue.arrayUnion([user.uid]),
      'updatedAt': FieldValue.serverTimestamp(),
    });

    await userRef.update({
      'joinedGroups': FieldValue.arrayUnion([widget.groupId]),
      'updatedAt': FieldValue.serverTimestamp(),
    });

    _showMessage('Joined group successfully.');
  }

  Future<void> _leaveGroup() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      _showMessage('Please login first.');
      return;
    }

    final firestore = FirebaseFirestore.instance;
    final groupRef = firestore.collection('groups').doc(widget.groupId);
    final userRef = firestore.collection('users').doc(user.uid);

    await groupRef.update({
      'members': FieldValue.arrayRemove([user.uid]),
      'updatedAt': FieldValue.serverTimestamp(),
    });

    await userRef.update({
      'joinedGroups': FieldValue.arrayRemove([widget.groupId]),
      'updatedAt': FieldValue.serverTimestamp(),
    });

    _showMessage('Left group successfully.');
  }

  Future<void> _deleteGroup(Map<String, dynamic> groupData) async {
    final shouldDelete = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(22),
          ),
          title: const Text(
            'Delete Group?',
            style: TextStyle(fontWeight: FontWeight.w900),
          ),
          content: const Text(
            'This will permanently delete the group and remove it from member profiles.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              style: ElevatedButton.styleFrom(
                backgroundColor: dangerColor,
                foregroundColor: Colors.white,
              ),
              child: const Text('Delete'),
            ),
          ],
        );
      },
    );

    if (shouldDelete != true) return;

    final firestore = FirebaseFirestore.instance;
    final batch = firestore.batch();
    final groupRef = firestore.collection('groups').doc(widget.groupId);
    final userRefs = <String, DocumentReference<Map<String, dynamic>>>{};

    for (final memberId in _memberIds(groupData)) {
      userRefs[memberId] = firestore.collection('users').doc(memberId);
    }

    final joinedGroupsQuery = await firestore
        .collection('users')
        .where('joinedGroups', arrayContains: widget.groupId)
        .get();

    for (final userDoc in joinedGroupsQuery.docs) {
      userRefs[userDoc.id] = userDoc.reference;
    }

    for (final userRef in userRefs.values) {
      batch.update(userRef, {
        'joinedGroups': FieldValue.arrayRemove([widget.groupId]),
        'updatedAt': FieldValue.serverTimestamp(),
      });
    }

    batch.delete(groupRef);
    await batch.commit();

    if (!mounted) return;
    _showMessage('Group deleted successfully.');
    Navigator.pop(context);
  }

  Future<void> _showOwnerLeaveOptions(Map<String, dynamic> groupData) async {
    final choice = await showDialog<String>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(22),
          ),
          title: const Text(
            'You are the group admin',
            style: TextStyle(fontWeight: FontWeight.w900),
          ),
          content: const Text(
            'Transfer ownership to another member before leaving, or delete the group.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, 'transfer'),
              child: const Text('Transfer'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(dialogContext, 'delete'),
              style: ElevatedButton.styleFrom(
                backgroundColor: dangerColor,
                foregroundColor: Colors.white,
              ),
              child: const Text('Delete'),
            ),
          ],
        );
      },
    );

    if (choice == 'transfer') {
      await _transferOwnership(groupData);
    }

    if (choice == 'delete') {
      await _deleteGroup(groupData);
    }
  }

  Future<void> _transferOwnership(Map<String, dynamic> groupData) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    final firestore = FirebaseFirestore.instance;
    final usersSnapshot = await firestore.collection('users').get();
    final candidates = usersSnapshot.docs.where((doc) {
      return doc.id != user.uid && _memberIds(groupData).contains(doc.id);
    }).toList();

    if (!mounted) return;

    if (candidates.isEmpty) {
      await showDialog<void>(
        context: context,
        builder: (dialogContext) {
          return AlertDialog(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(22),
            ),
            title: const Text(
              'No member to transfer to',
              style: TextStyle(fontWeight: FontWeight.w900),
            ),
            content: const Text(
              'Add another member first, or delete the group instead.',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialogContext),
                child: const Text('OK'),
              ),
            ],
          );
        },
      );
      return;
    }

    String selectedUserId = candidates.first.id;

    final newOwnerId = await showDialog<String>(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(22),
              ),
              title: const Text(
                'Transfer Ownership',
                style: TextStyle(fontWeight: FontWeight.w900),
              ),
              content: DropdownButtonFormField<String>(
                initialValue: selectedUserId,
                isExpanded: true,
                decoration: const InputDecoration(labelText: 'New Admin'),
                items: candidates.map((doc) {
                  final data = doc.data();
                  final name = safeText(data['name'], 'Unnamed User');
                  final email = safeText(data['email'], '');

                  return DropdownMenuItem(
                    value: doc.id,
                    child: Text(email.isEmpty ? name : '$name ($email)'),
                  );
                }).toList(),
                onChanged: (value) {
                  if (value == null) return;
                  setDialogState(() {
                    selectedUserId = value;
                  });
                },
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(dialogContext),
                  child: const Text('Cancel'),
                ),
                ElevatedButton(
                  onPressed: () => Navigator.pop(dialogContext, selectedUserId),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: primary,
                    foregroundColor: Colors.white,
                  ),
                  child: const Text('Transfer'),
                ),
              ],
            );
          },
        );
      },
    );

    if (newOwnerId == null) return;

    final groupRef = firestore.collection('groups').doc(widget.groupId);
    final currentUserRef = firestore.collection('users').doc(user.uid);
    final batch = firestore.batch();

    batch.update(groupRef, {
      'adminId': newOwnerId,
      'members': FieldValue.arrayRemove([user.uid]),
      'updatedAt': FieldValue.serverTimestamp(),
    });

    batch.update(currentUserRef, {
      'joinedGroups': FieldValue.arrayRemove([widget.groupId]),
      'updatedAt': FieldValue.serverTimestamp(),
    });

    await batch.commit();

    if (!mounted) return;
    _showMessage('Ownership transferred and you left the group.');
    Navigator.pop(context);
  }

  Future<void> _transferOwnershipTo({
    required String memberId,
    required String memberName,
  }) async {
    await FirebaseFirestore.instance
        .collection('groups')
        .doc(widget.groupId)
        .update({
          'adminId': memberId,
          'members': FieldValue.arrayUnion([memberId]),
          'updatedAt': FieldValue.serverTimestamp(),
        });

    await FirebaseFirestore.instance.collection('users').doc(memberId).update({
      'joinedGroups': FieldValue.arrayUnion([widget.groupId]),
      'updatedAt': FieldValue.serverTimestamp(),
    });

    _showMessage('Ownership transferred to $memberName.');
  }

  Future<void> _kickMember({
    required String memberId,
    required String memberName,
  }) async {
    await FirebaseFirestore.instance
        .collection('groups')
        .doc(widget.groupId)
        .update({
          'members': FieldValue.arrayRemove([memberId]),
          'updatedAt': FieldValue.serverTimestamp(),
        });

    await FirebaseFirestore.instance.collection('users').doc(memberId).update({
      'joinedGroups': FieldValue.arrayRemove([widget.groupId]),
      'updatedAt': FieldValue.serverTimestamp(),
    });

    _showMessage('$memberName removed from the group.');
  }

  void _showMemberOptions({
    required String memberId,
    required String memberName,
  }) {
    showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(22),
          ),
          title: Text(
            memberName,
            style: const TextStyle(fontWeight: FontWeight.w900),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: () async {
                    Navigator.pop(dialogContext);
                    await _transferOwnershipTo(
                      memberId: memberId,
                      memberName: memberName,
                    );
                  },
                  icon: const Icon(Icons.admin_panel_settings_rounded),
                  label: const Text('Transfer Group Ownership'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: primary,
                    foregroundColor: Colors.white,
                  ),
                ),
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: () async {
                    Navigator.pop(dialogContext);
                    await _kickMember(
                      memberId: memberId,
                      memberName: memberName,
                    );
                  },
                  icon: const Icon(Icons.person_remove_rounded),
                  label: const Text('Kick Person'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: dangerColor,
                    foregroundColor: Colors.white,
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  void _showSprintThreeMessage() {
    showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(22),
          ),
          title: const Text(
            'Create Activity',
            style: TextStyle(fontWeight: FontWeight.w900),
          ),
          content: const Text('This feature is for Sprint 3.'),
          actions: [
            ElevatedButton(
              onPressed: () => Navigator.pop(dialogContext),
              style: ElevatedButton.styleFrom(
                backgroundColor: primary,
                foregroundColor: Colors.white,
              ),
              child: const Text('OK'),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final currentUser = FirebaseAuth.instance.currentUser;

    if (currentUser == null) {
      return const Scaffold(body: Center(child: Text('Please login first.')));
    }

    return Scaffold(
      backgroundColor: background,
      appBar: AppBar(
        elevation: 0,
        backgroundColor: background,
        iconTheme: const IconThemeData(color: darkText),
      ),
      body: StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
        stream: FirebaseFirestore.instance
            .collection('groups')
            .doc(widget.groupId)
            .snapshots(),
        builder: (context, groupSnapshot) {
          if (groupSnapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (!groupSnapshot.hasData || groupSnapshot.data?.exists != true) {
            return const Center(
              child: Text(
                'Group not found.',
                style: TextStyle(color: greyText, fontWeight: FontWeight.w700),
              ),
            );
          }

          final groupData = groupSnapshot.data!.data() ?? {};
          final groupName = safeText(groupData['name'], widget.groupName);
          final groupDescription = safeText(
            groupData['description'],
            widget.groupDescription,
          );
          final groupCategory = safeText(
            groupData['category'],
            widget.groupCategory,
          );
          final adminId = _adminId(groupData);
          final createdAt = groupData['createdAt'] is Timestamp
              ? groupData['createdAt'] as Timestamp
              : widget.createdAt;
          final memberIds = _memberIds(groupData);
          final isOwner = adminId == currentUser.uid;
          final isJoined = memberIds.contains(currentUser.uid);

          return SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Group Details',
                  style: TextStyle(color: greyText, fontSize: 16),
                ),
                const SizedBox(height: 8),
                Text(
                  groupName,
                  style: const TextStyle(
                    fontSize: 36,
                    fontWeight: FontWeight.w900,
                    color: darkText,
                  ),
                ),
                const SizedBox(height: 30),
                _buildMainCard(
                  groupName: groupName,
                  groupDescription: groupDescription,
                  groupCategory: groupCategory,
                  adminId: adminId,
                  createdAt: createdAt,
                  memberCount: memberIds.length,
                  isOwner: isOwner,
                  isJoined: isJoined,
                  groupData: groupData,
                ),
                const SizedBox(height: 22),
                _buildMembersSection(memberIds: memberIds, adminId: adminId),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildMainCard({
    required String groupName,
    required String groupDescription,
    required String groupCategory,
    required String adminId,
    required Timestamp? createdAt,
    required int memberCount,
    required bool isOwner,
    required bool isJoined,
    required Map<String, dynamic> groupData,
  }) {
    return FutureBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      future: FirebaseFirestore.instance.collection('users').doc(adminId).get(),
      builder: (context, adminSnapshot) {
        final adminData = adminSnapshot.data?.data() ?? {};
        final adminName = safeText(adminData['name'], 'Admin');
        final adminEmail = safeText(adminData['email'], '');

        return Container(
          width: double.infinity,
          padding: const EdgeInsets.all(22),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(30),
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
                    color: primary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(height: 24),
              Text(
                groupName,
                style: const TextStyle(
                  fontSize: 30,
                  fontWeight: FontWeight.w900,
                  color: darkText,
                ),
              ),
              const SizedBox(height: 16),
              Text(
                memberCount == 1 ? '1 member' : '$memberCount members',
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: greyText,
                ),
              ),
              const SizedBox(height: 24),
              Text(
                groupDescription,
                style: const TextStyle(
                  fontSize: 17,
                  height: 1.7,
                  color: greyText,
                ),
              ),
              const SizedBox(height: 30),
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
                      adminEmail.isEmpty
                          ? adminName
                          : 'Name: $adminName\nEmail: $adminEmail',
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
              const SizedBox(height: 22),
              _buildActionButtons(
                isOwner: isOwner,
                isJoined: isJoined,
                groupData: groupData,
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildActionButtons({
    required bool isOwner,
    required bool isJoined,
    required Map<String, dynamic> groupData,
  }) {
    return Column(
      children: [
        if (isOwner) ...[
          SizedBox(
            width: double.infinity,
            height: 54,
            child: ElevatedButton.icon(
              onPressed: _showSprintThreeMessage,
              icon: const Icon(Icons.event_available_rounded),
              label: const Text('Create Activity'),
              style: ElevatedButton.styleFrom(
                backgroundColor: primary,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(18),
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
        ],
        if (isOwner) ...[
          SizedBox(
            width: double.infinity,
            height: 54,
            child: OutlinedButton.icon(
              onPressed: () => _showOwnerLeaveOptions(groupData),
              icon: const Icon(Icons.logout_rounded),
              label: const Text('Leave Group'),
              style: OutlinedButton.styleFrom(
                foregroundColor: dangerColor,
                side: const BorderSide(color: dangerColor),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(18),
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            height: 54,
            child: ElevatedButton.icon(
              onPressed: () => _deleteGroup(groupData),
              icon: const Icon(Icons.delete_rounded),
              label: const Text('Delete Group'),
              style: ElevatedButton.styleFrom(
                backgroundColor: dangerColor,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(18),
                ),
              ),
            ),
          ),
        ] else
          SizedBox(
            width: double.infinity,
            height: 54,
            child: ElevatedButton(
              onPressed: isJoined ? _leaveGroup : _joinGroup,
              style: ElevatedButton.styleFrom(
                backgroundColor: isJoined ? dangerColor : primary,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(18),
                ),
              ),
              child: Text(
                isJoined ? 'Leave Group' : 'Join Group',
                style: const TextStyle(fontWeight: FontWeight.w900),
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildMembersSection({
    required Set<String> memberIds,
    required String adminId,
  }) {
    final currentUserId = FirebaseAuth.instance.currentUser?.uid ?? '';
    final canManageMembers = currentUserId == adminId;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(30),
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
          const Text(
            'Members',
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.w900,
              color: darkText,
            ),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: memberSearchController,
            textInputAction: TextInputAction.search,
            onSubmitted: (_) => _applyMemberSearch(),
            decoration: InputDecoration(
              hintText: 'Search members...',
              prefixIcon: const Icon(Icons.search_rounded, color: greyText),
              suffixIcon: IconButton(
                onPressed: _applyMemberSearch,
                icon: const Icon(Icons.arrow_forward_rounded, color: primary),
              ),
              filled: true,
              fillColor: const Color(0xFFF9FAFB),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(20),
                borderSide: BorderSide(color: Colors.grey.shade200),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(20),
                borderSide: BorderSide(color: Colors.grey.shade200),
              ),
              focusedBorder: const OutlineInputBorder(
                borderRadius: BorderRadius.all(Radius.circular(20)),
                borderSide: BorderSide(color: primary, width: 2),
              ),
            ),
          ),
          const SizedBox(height: 18),
          StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
            stream: FirebaseFirestore.instance.collection('users').snapshots(),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }

              if (snapshot.hasError) {
                return const Text(
                  'Unable to load members.',
                  style: TextStyle(color: dangerColor),
                );
              }

              final query = memberSearchText.toLowerCase();
              final members = (snapshot.data?.docs ?? []).where((doc) {
                if (!memberIds.contains(doc.id)) return false;

                final data = doc.data();
                final name = safeText(data['name'], '').toLowerCase();
                final email = safeText(data['email'], '').toLowerCase();

                return query.isEmpty ||
                    name.contains(query) ||
                    email.contains(query);
              }).toList();

              if (members.isEmpty) {
                return const Text(
                  'No members found.',
                  style: TextStyle(
                    color: greyText,
                    fontWeight: FontWeight.w700,
                  ),
                );
              }

              return Column(
                children: members.map((doc) {
                  final data = doc.data();
                  final name = safeText(data['name'], 'Unnamed User');
                  final email = safeText(data['email'], 'No email');
                  final isAdmin = doc.id == adminId;

                  return _memberTile(
                    memberId: doc.id,
                    name: name,
                    email: email,
                    isAdmin: isAdmin,
                    canManage: canManageMembers && !isAdmin,
                  );
                }).toList(),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _memberTile({
    required String memberId,
    required String name,
    required String email,
    required bool isAdmin,
    required bool canManage,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFF9FAFB),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        children: [
          CircleAvatar(
            backgroundColor: const Color(0xFFEDE9FE),
            child: Text(
              name.isEmpty ? 'U' : name[0].toUpperCase(),
              style: const TextStyle(
                color: primary,
                fontWeight: FontWeight.w900,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  style: const TextStyle(
                    color: darkText,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 4),
                Text(email, style: const TextStyle(color: greyText)),
              ],
            ),
          ),
          if (isAdmin)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: primary.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(14),
              ),
              child: const Text(
                'Admin',
                style: TextStyle(
                  color: primary,
                  fontWeight: FontWeight.w900,
                  fontSize: 12,
                ),
              ),
            )
          else if (canManage)
            IconButton(
              onPressed: () {
                _showMemberOptions(memberId: memberId, memberName: name);
              },
              icon: const Icon(Icons.more_vert_rounded, color: greyText),
            ),
        ],
      ),
    );
  }

  Widget _detailRow(IconData icon, String title, String value) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: const Color(0xFFEDE9FE),
            borderRadius: BorderRadius.circular(14),
          ),
          child: Icon(icon, color: primary, size: 22),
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
                  height: 1.4,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
