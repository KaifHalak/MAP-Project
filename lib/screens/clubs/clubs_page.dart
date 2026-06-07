import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import 'group_detail_page.dart';
import 'group_request_form_page.dart';

class ClubsPage extends StatefulWidget {
  final bool isAdmin;

  const ClubsPage({super.key, required this.isAdmin});

  @override
  State<ClubsPage> createState() => _ClubsPageState();
}

class _ClubsPageState extends State<ClubsPage> {
  final searchController = TextEditingController();

  String selectedFilter = 'All';
  String searchText = '';

  static const Color primary = Color(0xFF7257F5);
  static const Color background = Color(0xFFF2F5FF);
  static const Color darkText = Color(0xFF111827);
  static const Color greyText = Color(0xFF6B7280);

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

  Future<void> joinGroup(BuildContext context, String groupId) async {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      showMessage(context, 'Please login first.');
      return;
    }

    final groupRef = FirebaseFirestore.instance
        .collection('groups')
        .doc(groupId);
    final userRef = FirebaseFirestore.instance
        .collection('users')
        .doc(user.uid);

    await groupRef.update({
      'members': FieldValue.arrayUnion([user.uid]),
      'updatedAt': FieldValue.serverTimestamp(),
    });

    await userRef.update({
      'joinedGroups': FieldValue.arrayUnion([groupId]),
      'updatedAt': FieldValue.serverTimestamp(),
    });

    if (!context.mounted) return;
    showMessage(context, 'Joined group successfully.');
  }

  Future<void> leaveGroup(BuildContext context, String groupId) async {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      showMessage(context, 'Please login first.');
      return;
    }

    final groupRef = FirebaseFirestore.instance
        .collection('groups')
        .doc(groupId);
    final userRef = FirebaseFirestore.instance
        .collection('users')
        .doc(user.uid);

    await groupRef.update({
      'members': FieldValue.arrayRemove([user.uid]),
      'updatedAt': FieldValue.serverTimestamp(),
    });

    await userRef.update({
      'joinedGroups': FieldValue.arrayRemove([groupId]),
      'updatedAt': FieldValue.serverTimestamp(),
    });

    if (!context.mounted) return;
    showMessage(context, 'Left group successfully.');
  }

  Future<void> createGroup({
    required String name,
    required String description,
    required String category,
  }) async {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      showMessage(context, 'Please login first.');
      return;
    }

    final groupRef = await FirebaseFirestore.instance.collection('groups').add({
      'name': name,
      'description': description,
      'category': category,
      'createdBy': user.uid,
      'adminId': user.uid,
      'createdByEmail': user.email ?? '',
      'members': [user.uid],
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    });

    await FirebaseFirestore.instance.collection('users').doc(user.uid).update({
      'joinedGroups': FieldValue.arrayUnion([groupRef.id]),
      'updatedAt': FieldValue.serverTimestamp(),
    });

    if (!mounted) return;
    showMessage(context, 'Group created successfully.');
  }

  Future<void> updateGroup({
    required String groupId,
    required String name,
    required String description,
    required String category,
  }) async {
    await FirebaseFirestore.instance.collection('groups').doc(groupId).update({
      'name': name,
      'description': description,
      'category': category,
      'updatedAt': FieldValue.serverTimestamp(),
    });

    if (!mounted) return;
    showMessage(context, 'Group updated successfully.');
  }

  Future<void> deleteGroup(BuildContext context, String groupId) async {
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
            'This will permanently delete the group and remove it from users joined groups.',
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext, false);
              },
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.pop(dialogContext, true);
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red,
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

    final groupRef = firestore.collection('groups').doc(groupId);
    batch.delete(groupRef);

    final joinedGroupsQuery = await firestore
        .collection('users')
        .where('joinedGroups', arrayContains: groupId)
        .get();

    for (final userDoc in joinedGroupsQuery.docs) {
      batch.update(userDoc.reference, {
        'joinedGroups': FieldValue.arrayRemove([groupId]),
        'updatedAt': FieldValue.serverTimestamp(),
      });
    }

    await batch.commit();

    if (!context.mounted) return;
    showMessage(context, 'Group deleted successfully.');
  }

  void showCreateGroupDialog() {
    showGroupDialog(
      title: 'Create Group',
      actionText: 'Create',
      onSubmit:
          ({
            required String name,
            required String description,
            required String category,
          }) async {
            await createGroup(
              name: name,
              description: description,
              category: category,
            );
          },
    );
  }

  void showEditGroupDialog({
    required String groupId,
    required String currentName,
    required String currentDescription,
    required String currentCategory,
  }) {
    showGroupDialog(
      title: 'Edit Group',
      actionText: 'Save',
      initialName: currentName,
      initialDescription: currentDescription,
      initialCategory: currentCategory,
      onSubmit:
          ({
            required String name,
            required String description,
            required String category,
          }) async {
            await updateGroup(
              groupId: groupId,
              name: name,
              description: description,
              category: category,
            );
          },
    );
  }

  void showGroupDialog({
    required String title,
    required String actionText,
    String initialName = '',
    String initialDescription = '',
    String initialCategory = 'General',
    required Future<void> Function({
      required String name,
      required String description,
      required String category,
    })
    onSubmit,
  }) {
    final nameController = TextEditingController(text: initialName);
    final descriptionController = TextEditingController(
      text: initialDescription,
    );
    final categoryController = TextEditingController(text: initialCategory);

    showDialog(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
          ),
          title: Text(
            title,
            style: const TextStyle(fontWeight: FontWeight.w900),
          ),
          content: SingleChildScrollView(
            child: Column(
              children: [
                TextField(
                  controller: nameController,
                  decoration: const InputDecoration(
                    labelText: 'Group Name',
                    hintText: 'Futsal',
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: categoryController,
                  decoration: const InputDecoration(
                    labelText: 'Category',
                    hintText: 'Sports',
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: descriptionController,
                  maxLines: 3,
                  decoration: const InputDecoration(
                    labelText: 'Description',
                    hintText: 'Describe the group...',
                  ),
                ),
              ],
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
              onPressed: () async {
                final name = nameController.text.trim();
                final category = categoryController.text.trim();
                final description = descriptionController.text.trim();

                if (name.isEmpty || category.isEmpty || description.isEmpty) {
                  showMessage(context, 'Please fill all fields.');
                  return;
                }

                Navigator.pop(dialogContext);

                await onSubmit(
                  name: name,
                  description: description,
                  category: category,
                );
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: primary,
                foregroundColor: Colors.white,
              ),
              child: Text(actionText),
            ),
          ],
        );
      },
    );
  }

  void showMessage(BuildContext context, String message) {
    if (!context.mounted) return;

    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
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

  List<QueryDocumentSnapshot<Map<String, dynamic>>> filterGroups({
    required List<QueryDocumentSnapshot<Map<String, dynamic>>> groups,
    required List<String> joinedGroups,
    required String currentUserId,
  }) {
    return groups.where((doc) {
      final data = doc.data();

      final name = safeText(data['name'], '').toLowerCase();
      final description = safeText(data['description'], '').toLowerCase();
      final category = safeText(data['category'], '').toLowerCase();
      final createdBy = safeText(data['createdBy'], '');
      final members = safeStringList(data['members']);

      final query = searchText.toLowerCase();

      final matchesSearch =
          query.isEmpty ||
          name.contains(query) ||
          description.contains(query) ||
          category.contains(query);

      final isJoined =
          joinedGroups.contains(doc.id) || members.contains(currentUserId);
      final isMyGroup = createdBy == currentUserId;

      if (!matchesSearch) return false;

      if (selectedFilter == 'Joined') {
        return isJoined;
      }

      if (selectedFilter == 'My Groups') {
        return isMyGroup;
      }

      return true;
    }).toList();
  }

  List<QueryDocumentSnapshot<Map<String, dynamic>>> sortGroups(
    List<QueryDocumentSnapshot<Map<String, dynamic>>> groups,
  ) {
    final sortedGroups = [...groups];

    sortedGroups.sort((a, b) {
      final aTime = a.data()['createdAt'];
      final bTime = b.data()['createdAt'];

      if (aTime is Timestamp && bTime is Timestamp) {
        return bTime.compareTo(aTime);
      }

      return 0;
    });

    return sortedGroups;
  }

  @override
  void dispose() {
    searchController.dispose();
    super.dispose();
  }

  void applySearch() {
    setState(() {
      searchText = searchController.text.trim();
    });
  }

  @override
  Widget build(BuildContext context) {
    final currentUser = FirebaseAuth.instance.currentUser;

    if (currentUser == null) {
      return const Center(child: Text('Please login first.'));
    }

    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance
          .collection('users')
          .doc(currentUser.uid)
          .snapshots(),
      builder: (context, userSnapshot) {
        final userData = userSnapshot.data?.data() ?? {};

        final userName = safeText(userData['name'], 'Student');
        final userEmail = safeText(userData['email'], currentUser.email ?? '');
        final initial = getInitial(userName, userEmail);

        final joinedGroups = {
          ...safeStringList(userData['joinedGroups']),
        }.toList();

        return Container(
          color: background,
          child: SafeArea(
            child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
              stream: FirebaseFirestore.instance
                  .collection('groups')
                  .snapshots(),
              builder: (context, groupSnapshot) {
                if (groupSnapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }

                if (groupSnapshot.hasError) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Text(
                        'Error loading groups:\n${groupSnapshot.error}',
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: Colors.red,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  );
                }

                final allGroups = sortGroups(groupSnapshot.data?.docs ?? []);

                final filteredGroups = filterGroups(
                  groups: allGroups,
                  joinedGroups: joinedGroups,
                  currentUserId: currentUser.uid,
                );

                return SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(20, 18, 20, 130),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildHeader(initial),
                      const SizedBox(height: 36),
                      _buildBrowseHeader(),
                      const SizedBox(height: 20),
                      _buildSearchBox(),
                      const SizedBox(height: 18),
                      _buildFilterChips(),
                      const SizedBox(height: 24),

                      if (allGroups.isEmpty)
                        _buildEmptyState(
                          title: 'No groups found',
                          subtitle: widget.isAdmin
                              ? 'Tap Create to add your first group.'
                              : 'No groups are available yet.',
                        )
                      else if (filteredGroups.isEmpty)
                        _buildEmptyState(
                          title: 'No matching groups',
                          subtitle:
                              'Try another search keyword or change the filter.',
                        )
                      else
                        ListView.separated(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          itemCount: filteredGroups.length,
                          separatorBuilder: (context, index) {
                            return const SizedBox(height: 18);
                          },
                          itemBuilder: (context, index) {
                            final doc = filteredGroups[index];
                            final data = doc.data();

                            final name = safeText(
                              data['name'],
                              'Unnamed Group',
                            );
                            final description = safeText(
                              data['description'],
                              'No description available.',
                            );
                            final category = safeText(
                              data['category'],
                              'General',
                            );
                            final members = safeStringList(data['members']);
                            final createdBy = safeText(data['createdBy'], '');

                            final isJoined =
                                joinedGroups.contains(doc.id) ||
                                members.contains(currentUser.uid);

                            return _buildGroupCard(
                              context: context,
                              groupId: doc.id,
                              name: name,
                              description: description,
                              category: category,
                              memberCount: members.length,
                              isJoined: isJoined,
                              createdBy: createdBy,
                              createdAt: data['createdAt'] is Timestamp
                                  ? data['createdAt'] as Timestamp
                                  : null,
                            );
                          },
                        ),
                    ],
                  ),
                );
              },
            ),
          ),
        );
      },
    );
  }

  Widget _buildHeader(String initial) {
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                widget.isAdmin ? 'Manage communities' : 'Discover communities',
                style: const TextStyle(
                  color: greyText,
                  fontSize: 16,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 6),
              const Text(
                'Groups',
                style: TextStyle(
                  color: darkText,
                  fontSize: 38,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ],
          ),
        ),
        Container(
          height: 58,
          width: 58,
          decoration: const BoxDecoration(
            color: Colors.white,
            shape: BoxShape.circle,
          ),
          alignment: Alignment.center,
          child: Text(
            initial,
            style: const TextStyle(
              color: primary,
              fontSize: 24,
              fontWeight: FontWeight.w900,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildBrowseHeader() {
    return Row(
      children: [
        Expanded(
          child: Text(
            widget.isAdmin ? 'Manage Groups' : 'Browse Groups',
            style: const TextStyle(
              color: darkText,
              fontSize: 28,
              fontWeight: FontWeight.w900,
            ),
          ),
        ),
        SizedBox(
          height: 54,
          child: ElevatedButton(
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const GroupRequestFormPage()),
              );
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: primary,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 26),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(18),
              ),
            ),
            child: const Text(
              'Create',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildSearchBox() {
    return TextField(
      controller: searchController,
      textInputAction: TextInputAction.search,
      onSubmitted: (_) => applySearch(),
      decoration: InputDecoration(
        hintText: 'Search groups or categories...',
        hintStyle: const TextStyle(
          color: greyText,
          fontSize: 18,
          fontWeight: FontWeight.w500,
        ),
        prefixIcon: const Icon(Icons.search_rounded, color: greyText),
        suffixIcon: IconButton(
          onPressed: applySearch,
          icon: const Icon(Icons.arrow_forward_rounded, color: primary),
        ),
        filled: true,
        fillColor: Colors.white,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 20,
          vertical: 20,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(24),
          borderSide: BorderSide(color: Colors.grey.shade200),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(24),
          borderSide: BorderSide(color: Colors.grey.shade200),
        ),
        focusedBorder: const OutlineInputBorder(
          borderRadius: BorderRadius.all(Radius.circular(24)),
          borderSide: BorderSide(color: primary, width: 2),
        ),
      ),
    );
  }

  Widget _buildFilterChips() {
    final filters = widget.isAdmin
        ? ['All', 'My Groups']
        : ['All', 'Joined', 'My Groups'];

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: filters.map((filter) {
          return Padding(
            padding: const EdgeInsets.only(right: 10),
            child: _FilterChipButton(
              label: filter,
              selected: selectedFilter == filter,
              onTap: () {
                setState(() {
                  selectedFilter = filter;
                });
              },
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildGroupCard({
    required BuildContext context,
    required String groupId,
    required String name,
    required String description,
    required String category,
    required int memberCount,
    required bool isJoined,
    required String createdBy,
    required Timestamp? createdAt,
  }) {
    return GestureDetector(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => GroupDetailPage(
              groupId: groupId,
              groupName: name,
              groupDescription: description,
              groupCategory: category,
              memberCount: memberCount,
              createdBy: createdBy,
              createdAt: createdAt,
            ),
          ),
        );
      },
      child: Container(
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
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 9,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFEFF3FF),
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: Text(
                    category,
                    style: const TextStyle(
                      color: primary,
                      fontSize: 15,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
                const Spacer(),
                if (widget.isAdmin)
                  PopupMenuButton<String>(
                    onSelected: (value) {
                      if (value == 'edit') {
                        showEditGroupDialog(
                          groupId: groupId,
                          currentName: name,
                          currentDescription: description,
                          currentCategory: category,
                        );
                      }

                      if (value == 'delete') {
                        deleteGroup(context, groupId);
                      }
                    },
                    itemBuilder: (context) {
                      return const [
                        PopupMenuItem(
                          value: 'edit',
                          child: Row(
                            children: [
                              Icon(Icons.edit_rounded),
                              SizedBox(width: 10),
                              Text('Edit'),
                            ],
                          ),
                        ),
                        PopupMenuItem(
                          value: 'delete',
                          child: Row(
                            children: [
                              Icon(Icons.delete_rounded, color: Colors.red),
                              SizedBox(width: 10),
                              Text('Delete'),
                            ],
                          ),
                        ),
                      ];
                    },
                  ),
              ],
            ),
            const SizedBox(height: 18),
            Text(
              name,
              style: const TextStyle(
                color: darkText,
                fontSize: 26,
                fontWeight: FontWeight.w900,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              memberCount == 1 ? '1 member' : '$memberCount members',
              style: const TextStyle(
                color: greyText,
                fontSize: 17,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 22),
            Text(
              description,
              style: const TextStyle(
                color: greyText,
                fontSize: 19,
                height: 1.55,
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(height: 24),

            if (widget.isAdmin)
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () {
                        showEditGroupDialog(
                          groupId: groupId,
                          currentName: name,
                          currentDescription: description,
                          currentCategory: category,
                        );
                      },
                      icon: const Icon(Icons.edit_rounded),
                      label: const Text('Edit'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: primary,
                        side: const BorderSide(color: primary),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(18),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: () {
                        deleteGroup(context, groupId);
                      },
                      icon: const Icon(Icons.delete_rounded),
                      label: const Text('Delete'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.red,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(18),
                        ),
                      ),
                    ),
                  ),
                ],
              )
            else if (!isJoined)
              SizedBox(
                width: double.infinity,
                height: 56,
                child: ElevatedButton(
                  onPressed: () async {
                    await joinGroup(context, groupId);
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: primary,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(18),
                    ),
                  ),
                  child: const Text(
                    'Join Group',
                    style: TextStyle(fontSize: 17, fontWeight: FontWeight.w900),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState({required String title, required String subtitle}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(28),
      ),
      child: Column(
        children: [
          const Icon(Icons.groups_rounded, size: 58, color: primary),
          const SizedBox(height: 14),
          Text(
            title,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: darkText,
              fontSize: 22,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            subtitle,
            textAlign: TextAlign.center,
            style: const TextStyle(color: greyText, height: 1.4),
          ),
        ],
      ),
    );
  }
}

class _FilterChipButton extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _FilterChipButton({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  static const Color primary = Color(0xFF7257F5);
  static const Color darkText = Color(0xFF111827);

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
        decoration: BoxDecoration(
          color: selected ? primary : Colors.white,
          borderRadius: BorderRadius.circular(22),
          boxShadow: selected
              ? [
                  BoxShadow(
                    color: primary.withValues(alpha: 0.22),
                    blurRadius: 14,
                    offset: const Offset(0, 6),
                  ),
                ]
              : [],
        ),
        child: Text(
          label,
          style: TextStyle(
            color: selected ? Colors.white : darkText.withValues(alpha: 0.65),
            fontSize: 16,
            fontWeight: FontWeight.w900,
          ),
        ),
      ),
    );
  }
}
