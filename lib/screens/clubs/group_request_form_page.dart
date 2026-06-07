import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

class GroupRequestFormPage extends StatefulWidget {
  const GroupRequestFormPage({super.key});

  @override
  State<GroupRequestFormPage> createState() => _GroupRequestFormPageState();
}

class _GroupRequestFormPageState extends State<GroupRequestFormPage> {
  final nameController = TextEditingController();
  final categoryController = TextEditingController();
  final descriptionController = TextEditingController();

  bool isSubmitting = false;

  Future<void> submitRequest() async {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      _showErrorMessage('Please login first.');
      return;
    }

    final name = nameController.text.trim();
    final category = categoryController.text.trim();
    final description = descriptionController.text.trim();

    if (name.isEmpty || category.isEmpty || description.isEmpty) {
      _showErrorMessage('Please fill all fields.');
      return;
    }

    setState(() {
      isSubmitting = true;
    });

    try {
      await FirebaseFirestore.instance.collection('groupRequests').add({
        'name': name,
        'description': description,
        'category': category,
        'requestedBy': user.uid,
        'requestedByEmail': user.email ?? '',
        'status': 'pending',
        'rejectionReason': '',
        'reviewedAt': null,
        'reviewedBy': null,
        'reviewedByEmail': '',
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });

      if (!mounted) return;

      _showSuccessMessage('Group request submitted successfully.');

      Navigator.pop(context);

      // Issue : After submission , the form page still shows the Failed to send request message, even though the request was successful.
      //This is because the _showMessage method is called after the Navigator.pop(context) which causes the message to be shown on the previous page instead of the form page.
    } catch (_) {
      if (mounted) {
        _showErrorMessage('Failed to send request. Please try again.');
      }
    } finally {
      if (mounted) {
        setState(() {
          isSubmitting = false;
        });
      }
    }
  }

  void _showSuccessMessage(String message) {
    _showMessage(message, const Color(0xFF10B981));
  }

  void _showErrorMessage(String message) {
    _showMessage(message, const Color.fromARGB(255, 166, 25, 46));
  }

  void _showMessage(String message, Color backgroundColor) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: backgroundColor,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
    );
  }

  @override
  void dispose() {
    nameController.dispose();
    categoryController.dispose();
    descriptionController.dispose();
    super.dispose();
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

      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),

        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            /// HEADER
            const Text(
              'Create Group',
              style: TextStyle(color: Color(0xFF6B7280), fontSize: 16),
            ),

            const SizedBox(height: 8),

            const Text(
              'Create Your Group',
              style: TextStyle(
                fontSize: 34,
                fontWeight: FontWeight.w900,
                color: Color(0xFF111827),
              ),
            ),

            const SizedBox(height: 14),

            const Text(
              'Fill in the details below to send your group request for approval.',
              style: TextStyle(
                fontSize: 16,
                height: 1.6,
                color: Color(0xFF6B7280),
              ),
            ),

            const SizedBox(height: 30),

            /// MAIN CARD
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(24),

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
                  /// GROUP NAME
                  _buildLabel('Group Name'),

                  const SizedBox(height: 10),

                  _buildTextField(
                    controller: nameController,
                    hint: 'Futsal Club',
                    icon: Icons.groups_rounded,
                  ),

                  const SizedBox(height: 24),

                  /// CATEGORY
                  _buildLabel('Category'),

                  const SizedBox(height: 10),

                  _buildTextField(
                    controller: categoryController,
                    hint: 'Sports',
                    icon: Icons.category_rounded,
                  ),

                  const SizedBox(height: 24),

                  /// DESCRIPTION
                  _buildLabel('Description'),

                  const SizedBox(height: 10),

                  _buildTextField(
                    controller: descriptionController,
                    hint: 'Describe what your group will do...',
                    icon: Icons.description_rounded,
                    maxLines: 5,
                  ),

                  const SizedBox(height: 34),

                  /// SUBMIT BUTTON
                  SizedBox(
                    width: double.infinity,
                    height: 58,

                    child: ElevatedButton(
                      onPressed: isSubmitting ? null : submitRequest,

                      style: ElevatedButton.styleFrom(
                        elevation: 0,
                        backgroundColor: const Color(0xFF7257F5),

                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(18),
                        ),
                      ),

                      child: isSubmitting
                          ? const SizedBox(
                              width: 24,
                              height: 24,
                              child: CircularProgressIndicator(
                                color: Colors.white,
                                strokeWidth: 2.5,
                              ),
                            )
                          : const Text(
                              'Submit Request',
                              style: TextStyle(
                                fontSize: 17,
                                fontWeight: FontWeight.w900,
                                color: Colors.white,
                              ),
                            ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLabel(String text) {
    return Text(
      text,
      style: const TextStyle(
        fontSize: 16,
        fontWeight: FontWeight.w800,
        color: Color(0xFF111827),
      ),
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String hint,
    required IconData icon,
    int maxLines = 1,
  }) {
    return TextField(
      controller: controller,
      maxLines: maxLines,

      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),

      decoration: InputDecoration(
        hintText: hint,
        hintStyle: const TextStyle(color: Color(0xFF9CA3AF)),

        prefixIcon: Icon(icon, color: const Color(0xFF7257F5)),

        filled: true,
        fillColor: const Color(0xFFF9FAFB),

        contentPadding: const EdgeInsets.symmetric(
          horizontal: 20,
          vertical: 18,
        ),

        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: BorderSide.none,
        ),

        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: BorderSide.none,
        ),

        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: const BorderSide(color: Color(0xFF7257F5), width: 2),
        ),
      ),
    );
  }
}
