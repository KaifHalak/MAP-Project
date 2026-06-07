import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

class EventsPage extends StatefulWidget {
  final bool isAdmin;

  const EventsPage({super.key, required this.isAdmin});

  @override
  State<EventsPage> createState() => _EventsPageState();
}

class _EventsPageState extends State<EventsPage> {
  final searchController = TextEditingController();

  String selectedFilter = 'All';
  String searchText = '';

  static const Color primary = Color(0xFF7257F5);
  static const Color purple = Color(0xFF864CF2);
  static const Color blue = Color(0xFF19A9E5);
  static const Color background = Color(0xFFF2F5FF);
  static const Color darkText = Color(0xFF111827);
  static const Color greyText = Color(0xFF6B7280);

  Future<void> joinEvent(BuildContext context, String eventId) async {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      showMessage(context, 'Please login first.');
      return;
    }

    final eventRef = FirebaseFirestore.instance
        .collection('events')
        .doc(eventId);
    final userRef = FirebaseFirestore.instance
        .collection('users')
        .doc(user.uid);

    await eventRef.update({
      'attendees': FieldValue.arrayUnion([user.uid]),
      'updatedAt': FieldValue.serverTimestamp(),
    });

    await userRef.update({
      'joinedEvents': FieldValue.arrayUnion([eventId]),
      'updatedAt': FieldValue.serverTimestamp(),
    });

    showMessage(context, 'Joined activity successfully.');
  }

  Future<void> leaveEvent(BuildContext context, String eventId) async {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      showMessage(context, 'Please login first.');
      return;
    }

    final eventRef = FirebaseFirestore.instance
        .collection('events')
        .doc(eventId);
    final userRef = FirebaseFirestore.instance
        .collection('users')
        .doc(user.uid);

    await eventRef.update({
      'attendees': FieldValue.arrayRemove([user.uid]),
      'updatedAt': FieldValue.serverTimestamp(),
    });

    await userRef.update({
      'joinedEvents': FieldValue.arrayRemove([eventId]),
      'updatedAt': FieldValue.serverTimestamp(),
    });

    showMessage(context, 'Left activity successfully.');
  }

  Future<void> createEvent({
    required String title,
    required String description,
    required String groupName,
    required String location,
    required DateTime eventDateTime,
  }) async {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      showMessage(context, 'Please login first.');
      return;
    }

    await FirebaseFirestore.instance.collection('events').add({
      'title': title,
      'description': description,
      'groupName': groupName,
      'location': location,
      'eventDateTime': Timestamp.fromDate(eventDateTime),
      'createdBy': user.uid,
      'createdByEmail': user.email ?? '',
      'attendees': [],
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    });

    if (!mounted) return;
    showMessage(context, 'Activity created successfully.');
  }

  Future<void> updateEvent({
    required String eventId,
    required String title,
    required String description,
    required String groupName,
    required String location,
    required DateTime eventDateTime,
  }) async {
    await FirebaseFirestore.instance.collection('events').doc(eventId).update({
      'title': title,
      'description': description,
      'groupName': groupName,
      'location': location,
      'eventDateTime': Timestamp.fromDate(eventDateTime),
      'updatedAt': FieldValue.serverTimestamp(),
    });

    if (!mounted) return;
    showMessage(context, 'Activity updated successfully.');
  }

  Future<void> deleteEvent(BuildContext context, String eventId) async {
    final shouldDelete = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(22),
          ),
          title: const Text(
            'Delete Activity?',
            style: TextStyle(fontWeight: FontWeight.w900),
          ),
          content: const Text(
            'This will permanently delete the activity and remove it from users joined activities.',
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

    final eventRef = firestore.collection('events').doc(eventId);
    batch.delete(eventRef);

    final joinedEventsQuery = await firestore
        .collection('users')
        .where('joinedEvents', arrayContains: eventId)
        .get();

    for (final userDoc in joinedEventsQuery.docs) {
      batch.update(userDoc.reference, {
        'joinedEvents': FieldValue.arrayRemove([eventId]),
        'updatedAt': FieldValue.serverTimestamp(),
      });
    }

    await batch.commit();

    if (!context.mounted) return;
    showMessage(context, 'Activity deleted successfully.');
  }

  void showCreateEventDialog() {
    showEventDialog(
      title: 'Create Activity',
      actionText: 'Create',
      onSubmit:
          ({
            required String title,
            required String description,
            required String groupName,
            required String location,
            required DateTime eventDateTime,
          }) async {
            await createEvent(
              title: title,
              description: description,
              groupName: groupName,
              location: location,
              eventDateTime: eventDateTime,
            );
          },
    );
  }

  void showEditEventDialog({
    required String eventId,
    required String currentTitle,
    required String currentDescription,
    required String currentGroupName,
    required String currentLocation,
    required DateTime currentEventDateTime,
  }) {
    showEventDialog(
      title: 'Edit Activity',
      actionText: 'Save',
      initialTitle: currentTitle,
      initialDescription: currentDescription,
      initialGroupName: currentGroupName,
      initialLocation: currentLocation,
      initialEventDateTime: currentEventDateTime,
      onSubmit:
          ({
            required String title,
            required String description,
            required String groupName,
            required String location,
            required DateTime eventDateTime,
          }) async {
            await updateEvent(
              eventId: eventId,
              title: title,
              description: description,
              groupName: groupName,
              location: location,
              eventDateTime: eventDateTime,
            );
          },
    );
  }

  void showEventDialog({
    required String title,
    required String actionText,
    String initialTitle = '',
    String initialDescription = '',
    String initialGroupName = 'Coding Club',
    String initialLocation = 'Computer Lab 2',
    DateTime? initialEventDateTime,
    required Future<void> Function({
      required String title,
      required String description,
      required String groupName,
      required String location,
      required DateTime eventDateTime,
    })
    onSubmit,
  }) {
    final titleController = TextEditingController(text: initialTitle);
    final descriptionController = TextEditingController(
      text: initialDescription,
    );
    final groupNameController = TextEditingController(text: initialGroupName);
    final locationController = TextEditingController(text: initialLocation);

    DateTime selectedDateTime =
        initialEventDateTime ?? DateTime.now().add(const Duration(days: 1));

    showDialog(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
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
                      controller: titleController,
                      decoration: const InputDecoration(
                        labelText: 'Activity Title',
                        hintText: 'Frontend Workshop',
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: groupNameController,
                      decoration: const InputDecoration(
                        labelText: 'Group Name',
                        hintText: 'Coding Club',
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: locationController,
                      decoration: const InputDecoration(
                        labelText: 'Location',
                        hintText: 'Computer Lab 2',
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: descriptionController,
                      maxLines: 3,
                      decoration: const InputDecoration(
                        labelText: 'Description',
                        hintText: 'Describe the activity...',
                      ),
                    ),
                    const SizedBox(height: 18),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () async {
                              final pickedDate = await showDatePicker(
                                context: dialogContext,
                                initialDate: selectedDateTime,
                                firstDate: DateTime.now(),
                                lastDate: DateTime.now().add(
                                  const Duration(days: 365),
                                ),
                              );

                              if (pickedDate == null) return;

                              setDialogState(() {
                                selectedDateTime = DateTime(
                                  pickedDate.year,
                                  pickedDate.month,
                                  pickedDate.day,
                                  selectedDateTime.hour,
                                  selectedDateTime.minute,
                                );
                              });
                            },
                            icon: const Icon(Icons.calendar_month_rounded),
                            label: Text(formatDateOnly(selectedDateTime)),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () async {
                              final pickedTime = await showTimePicker(
                                context: dialogContext,
                                initialTime: TimeOfDay.fromDateTime(
                                  selectedDateTime,
                                ),
                              );

                              if (pickedTime == null) return;

                              setDialogState(() {
                                selectedDateTime = DateTime(
                                  selectedDateTime.year,
                                  selectedDateTime.month,
                                  selectedDateTime.day,
                                  pickedTime.hour,
                                  pickedTime.minute,
                                );
                              });
                            },
                            icon: const Icon(Icons.access_time_rounded),
                            label: Text(formatTimeOnly(selectedDateTime)),
                          ),
                        ),
                      ],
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
                    final eventTitle = titleController.text.trim();
                    final groupName = groupNameController.text.trim();
                    final location = locationController.text.trim();
                    final description = descriptionController.text.trim();

                    if (eventTitle.isEmpty ||
                        groupName.isEmpty ||
                        location.isEmpty ||
                        description.isEmpty) {
                      showMessage(context, 'Please fill all fields.');
                      return;
                    }

                    Navigator.pop(dialogContext);

                    await onSubmit(
                      title: eventTitle,
                      description: description,
                      groupName: groupName,
                      location: location,
                      eventDateTime: selectedDateTime,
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

  List<QueryDocumentSnapshot<Map<String, dynamic>>> filterEvents({
    required List<QueryDocumentSnapshot<Map<String, dynamic>>> events,
    required List<String> joinedEvents,
    required String currentUserId,
  }) {
    return events.where((doc) {
      final data = doc.data();

      final title = data['title']?.toString().toLowerCase() ?? '';
      final description = data['description']?.toString().toLowerCase() ?? '';
      final groupName = data['groupName']?.toString().toLowerCase() ?? '';
      final location = data['location']?.toString().toLowerCase() ?? '';
      final createdBy = data['createdBy']?.toString() ?? '';
      final attendees = List.from(data['attendees'] ?? []);

      final query = searchText.toLowerCase();

      final matchesSearch =
          query.isEmpty ||
          title.contains(query) ||
          description.contains(query) ||
          groupName.contains(query) ||
          location.contains(query);

      final isJoined =
          joinedEvents.contains(doc.id) || attendees.contains(currentUserId);
      final isMyActivity = createdBy == currentUserId;

      if (!matchesSearch) return false;

      if (selectedFilter == 'Joined') {
        return isJoined;
      }

      if (selectedFilter == 'My Activities') {
        return isMyActivity;
      }

      return true;
    }).toList();
  }

  List<QueryDocumentSnapshot<Map<String, dynamic>>> sortEvents(
    List<QueryDocumentSnapshot<Map<String, dynamic>>> events,
  ) {
    final sortedEvents = [...events];

    sortedEvents.sort((a, b) {
      final aData = a.data();
      final bData = b.data();

      final aTime = aData['eventDateTime'];
      final bTime = bData['eventDateTime'];

      if (aTime is Timestamp && bTime is Timestamp) {
        return aTime.compareTo(bTime);
      }

      return 0;
    });

    return sortedEvents;
  }

  DateTime getEventDateTime(Map<String, dynamic> data) {
    final value = data['eventDateTime'];

    if (value is Timestamp) {
      return value.toDate();
    }

    return DateTime.now();
  }

  static String monthName(int month) {
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];

    return months[month - 1];
  }

  static String weekdayName(int weekday) {
    const days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

    return days[weekday - 1];
  }

  static String twoDigits(int value) {
    return value.toString().padLeft(2, '0');
  }

  static String formatDateOnly(DateTime dateTime) {
    return '${weekdayName(dateTime.weekday)} ${dateTime.day} ${monthName(dateTime.month)}';
  }

  static String formatTimeOnly(DateTime dateTime) {
    return '${twoDigits(dateTime.hour)}:${twoDigits(dateTime.minute)}';
  }

  String formatEventMeta(DateTime dateTime, String location) {
    return '${formatDateOnly(dateTime)}, ${formatTimeOnly(dateTime)} • $location';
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

        final userName = userData['name']?.toString() ?? 'Student';
        final userEmail =
            userData['email']?.toString() ?? currentUser.email ?? '';
        final initial = getInitial(userName, userEmail);

        final joinedEvents = List<String>.from(userData['joinedEvents'] ?? []);

        return Container(
          color: background,
          child: SafeArea(
            child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
              stream: FirebaseFirestore.instance
                  .collection('events')
                  .snapshots(),
              builder: (context, eventSnapshot) {
                if (eventSnapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }

                if (eventSnapshot.hasError) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Text(
                        'Error loading activities:\n${eventSnapshot.error}',
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: Colors.red,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  );
                }

                final allEvents = sortEvents(eventSnapshot.data?.docs ?? []);

                final filteredEvents = filterEvents(
                  events: allEvents,
                  joinedEvents: joinedEvents,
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

                      if (allEvents.isEmpty)
                        _buildEmptyState(
                          title: 'No activities found',
                          subtitle: widget.isAdmin
                              ? 'Tap Create to add your first activity.'
                              : 'No activities are available yet.',
                        )
                      else if (filteredEvents.isEmpty)
                        _buildEmptyState(
                          title: 'No matching activities',
                          subtitle:
                              'Try another search keyword or change the filter.',
                        )
                      else
                        ListView.separated(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          itemCount: filteredEvents.length,
                          separatorBuilder: (context, index) {
                            return const SizedBox(height: 18);
                          },
                          itemBuilder: (context, index) {
                            final doc = filteredEvents[index];
                            final data = doc.data();

                            final title =
                                data['title']?.toString() ??
                                'Untitled Activity';
                            final description =
                                data['description']?.toString() ??
                                'No description available.';
                            final groupName =
                                data['groupName']?.toString() ?? 'General';
                            final location =
                                data['location']?.toString() ?? 'No location';
                            final attendees = List.from(
                              data['attendees'] ?? [],
                            );
                            final eventDateTime = getEventDateTime(data);

                            final isJoined =
                                joinedEvents.contains(doc.id) ||
                                attendees.contains(currentUser.uid);

                            return _buildEventCard(
                              context: context,
                              eventId: doc.id,
                              title: title,
                              description: description,
                              groupName: groupName,
                              location: location,
                              eventDateTime: eventDateTime,
                              attendeeCount: attendees.length,
                              isJoined: isJoined,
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
                widget.isAdmin ? 'Manage activities' : 'Plan and join',
                style: const TextStyle(
                  color: greyText,
                  fontSize: 16,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 6),
              const Text(
                'Activities',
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
        const Expanded(
          child: Text(
            'Activities',
            style: TextStyle(
              color: darkText,
              fontSize: 28,
              fontWeight: FontWeight.w900,
            ),
          ),
        ),

        if (widget.isAdmin)
          SizedBox(
            height: 54,
            child: ElevatedButton(
              onPressed: showCreateEventDialog,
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
        hintText: 'Search activities...',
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
        ? ['All', 'My Activities']
        : ['All', 'Joined', 'My Activities'];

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

  Widget _buildEventCard({
    required BuildContext context,
    required String eventId,
    required String title,
    required String description,
    required String groupName,
    required String location,
    required DateTime eventDateTime,
    required int attendeeCount,
    required bool isJoined,
  }) {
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
                  groupName,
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
                      showEditEventDialog(
                        eventId: eventId,
                        currentTitle: title,
                        currentDescription: description,
                        currentGroupName: groupName,
                        currentLocation: location,
                        currentEventDateTime: eventDateTime,
                      );
                    }

                    if (value == 'delete') {
                      deleteEvent(context, eventId);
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
            title,
            style: const TextStyle(
              color: darkText,
              fontSize: 26,
              fontWeight: FontWeight.w900,
            ),
          ),

          const SizedBox(height: 12),

          Text(
            formatEventMeta(eventDateTime, location),
            style: const TextStyle(
              color: greyText,
              fontSize: 17,
              fontWeight: FontWeight.w700,
            ),
          ),

          const SizedBox(height: 10),

          Text(
            attendeeCount == 1
                ? '1 participant'
                : '$attendeeCount participants',
            style: const TextStyle(
              color: greyText,
              fontSize: 15,
              fontWeight: FontWeight.w600,
            ),
          ),

          const SizedBox(height: 24),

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
                      showEditEventDialog(
                        eventId: eventId,
                        currentTitle: title,
                        currentDescription: description,
                        currentGroupName: groupName,
                        currentLocation: location,
                        currentEventDateTime: eventDateTime,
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
                      deleteEvent(context, eventId);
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
          else
            SizedBox(
              width: double.infinity,
              height: 56,
              child: ElevatedButton(
                onPressed: () async {
                  if (isJoined) {
                    await leaveEvent(context, eventId);
                  } else {
                    await joinEvent(context, eventId);
                  }
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: isJoined ? Colors.red : primary,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(18),
                  ),
                ),
                child: Text(
                  isJoined ? 'Leave Activity' : 'Join Activity',
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
            ),
        ],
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
          const Icon(Icons.event_rounded, size: 58, color: primary),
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
