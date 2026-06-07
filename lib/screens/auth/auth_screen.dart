import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key});

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  bool isLogin = true;
  bool isLoading = false;
  bool obscurePassword = true;
  String selectedRole = 'student';

  final nameController = TextEditingController();
  final emailController = TextEditingController();
  final passwordController = TextEditingController();

  static const Color primary = Color(0xFF7257F5);
  static const Color purple = Color(0xFF864CF2);
  static const Color blue = Color(0xFF19A9E5);
  static const Color background = Color(0xFFF2F5FF);
  static const Color darkText = Color(0xFF1F2937);
  static const Color greyText = Color(0xFF6B7280);

  bool isGraduateEmail(String email) {
    return email.toLowerCase().trim().endsWith('@graduate.utm.my');
  }

  Future<void> submitAuth() async {
    final name = nameController.text.trim();
    final email = emailController.text.trim();
    final password = passwordController.text.trim();

    if (!isLogin && name.isEmpty) {
      showMessage('Please enter your name.');
      return;
    }

    if (email.isEmpty || password.isEmpty) {
      showMessage('Please enter email and password.');
      return;
    }

    if (!isGraduateEmail(email)) {
      showMessage('Only @graduate.utm.my emails are allowed.');
      return;
    }

    if (password.length < 6) {
      showMessage('Password must be at least 6 characters.');
      return;
    }

    setState(() {
      isLoading = true;
    });

    try {
      if (isLogin) {
        await loginUser(email, password);
      } else {
        await registerUser(name, email, password, selectedRole);
      }
    } on FirebaseAuthException catch (e) {
      if (e.code == 'network-request-failed') {
        showMessage(
          'Network error. Check emulator internet, then close and run the app again.',
        );
      } else if (e.code == 'user-not-found') {
        showMessage('No account found with this email.');
      } else if (e.code == 'wrong-password') {
        showMessage('Incorrect password.');
      } else if (e.code == 'invalid-credential') {
        showMessage('Invalid email or password.');
      } else if (e.code == 'email-already-in-use') {
        showMessage('This email is already registered. Please login.');
      } else {
        showMessage(e.message ?? 'Authentication failed.');
      }
    } catch (e) {
      showMessage('Something went wrong. Please try again.');
    }

    if (mounted) {
      setState(() {
        isLoading = false;
      });
    }
  }

  Future<void> registerUser(
    String name,
    String email,
    String password,
    String role,
  ) async {
    if (!isGraduateEmail(email)) {
      showMessage('Only @graduate.utm.my emails are allowed.');
      return;
    }

    final credential = await FirebaseAuth.instance
        .createUserWithEmailAndPassword(email: email, password: password);

    final user = credential.user;

    if (user == null) {
      showMessage('Registration failed. Please try again.');
      return;
    }

    await FirebaseFirestore.instance.collection('users').doc(user.uid).set({
      'uid': user.uid,
      'name': name,
      'email': email,
      'role': role,

      // No admin approval needed
      'status': 'approved',
      'approved': true,

      // Groups and events
      'joinedGroups': [],
      'joinedEvents': [],

      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    });

    if (!mounted) return;

    nameController.clear();
    passwordController.clear();

    showMessage('Registration successful. Welcome to Student Club App!');
  }

  Future<void> loginUser(String email, String password) async {
    if (!isGraduateEmail(email)) {
      showMessage('Only @graduate.utm.my emails are allowed.');
      return;
    }

    await FirebaseAuth.instance.signInWithEmailAndPassword(
      email: email,
      password: password,
    );

    if (!mounted) return;

    showMessage('Login successful.');
  }

  Future<void> forgotPassword() async {
    final email = emailController.text.trim();

    if (email.isEmpty) {
      showMessage('Enter your email first, then tap Forgot Password.');
      return;
    }

    if (!isGraduateEmail(email)) {
      showMessage('Only @graduate.utm.my emails are allowed.');
      return;
    }

    try {
      await FirebaseAuth.instance.sendPasswordResetEmail(email: email);

      showMessage(
        'Password reset email sent to $email. Check Inbox, Spam, Promotions, and All Mail.',
      );
    } on FirebaseAuthException catch (e) {
      if (e.code == 'network-request-failed') {
        showMessage('Network error. Check emulator internet and try again.');
      } else if (e.code == 'user-not-found') {
        showMessage('No account found with this email.');
      } else {
        showMessage('Reset failed: ${e.message}');
      }
    } catch (e) {
      showMessage('Reset failed. Please try again.');
    }
  }

  void showMessage(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  Widget buildTabButton({
    required String title,
    required bool selected,
    required VoidCallback onTap,
  }) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          height: 58,
          decoration: BoxDecoration(
            color: selected ? Colors.white : Colors.transparent,
            borderRadius: BorderRadius.circular(18),
            boxShadow: selected
                ? [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.06),
                      blurRadius: 14,
                      offset: const Offset(0, 6),
                    ),
                  ]
                : [],
          ),
          child: Center(
            child: Text(
              title,
              style: TextStyle(
                color: selected ? primary : Colors.black54,
                fontSize: 19,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ),
      ),
    );
  }

  InputDecoration fieldDecoration({
    required String hint,
    required IconData icon,
    Widget? suffixIcon,
  }) {
    return InputDecoration(
      hintText: hint,
      prefixIcon: Icon(icon),
      suffixIcon: suffixIcon,
      filled: true,
      fillColor: Colors.white,
      contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 18),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(20),
        borderSide: BorderSide(color: Colors.grey.shade300),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(20),
        borderSide: BorderSide(color: Colors.grey.shade300),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(20),
        borderSide: const BorderSide(color: primary, width: 2),
      ),
    );
  }

  @override
  void dispose() {
    nameController.dispose();
    emailController.dispose();
    passwordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: background,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(22),
          child: Column(
            children: [
              const SizedBox(height: 10),

              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(26),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(32),
                  gradient: const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [primary, purple, blue],
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      height: 72,
                      width: 72,
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.18),
                        borderRadius: BorderRadius.circular(24),
                      ),
                      child: const Center(
                        child: Text(
                          'SC',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 26,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 26),
                    const Text(
                      'Student Club\nApp',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 38,
                        height: 1.1,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 20),
                    const Text(
                      'Discover clubs, create activities,\nand stay connected on campus.',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 20,
                        height: 1.5,
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 26),

              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.75),
                  borderRadius: BorderRadius.circular(24),
                ),
                child: Row(
                  children: [
                    buildTabButton(
                      title: 'Login',
                      selected: isLogin,
                      onTap: () {
                        setState(() {
                          isLogin = true;
                        });
                      },
                    ),
                    buildTabButton(
                      title: 'Register',
                      selected: !isLogin,
                      onTap: () {
                        setState(() {
                          isLogin = false;
                        });
                      },
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 26),

              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(22),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(32),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (!isLogin) ...[
                      const Text(
                        'Name',
                        style: TextStyle(
                          color: darkText,
                          fontSize: 17,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      const SizedBox(height: 10),
                      TextField(
                        controller: nameController,
                        decoration: fieldDecoration(
                          hint: 'Enter your name',
                          icon: Icons.person_outline,
                        ),
                      ),
                      const SizedBox(height: 18),

                      const Text(
                        'Role',
                        style: TextStyle(
                          color: darkText,
                          fontSize: 17,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      const SizedBox(height: 10),
                      DropdownButtonFormField<String>(
                        initialValue: selectedRole,
                        decoration: fieldDecoration(
                          hint: 'Select role',
                          icon: Icons.verified_user_outlined,
                        ),
                        items: const [
                          DropdownMenuItem(
                            value: 'student',
                            child: Text('Student'),
                          ),
                          DropdownMenuItem(
                            value: 'super_admin',
                            child: Text('Super Admin'),
                          ),
                        ],
                        onChanged: (value) {
                          if (value == null) return;

                          setState(() {
                            selectedRole = value;
                          });
                        },
                      ),
                      const SizedBox(height: 18),
                    ],

                    const Text(
                      'Email',
                      style: TextStyle(
                        color: darkText,
                        fontSize: 17,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: emailController,
                      keyboardType: TextInputType.emailAddress,
                      decoration: fieldDecoration(
                        hint: 'yourname@graduate.utm.my',
                        icon: Icons.email_outlined,
                      ),
                    ),

                    const SizedBox(height: 18),

                    const Text(
                      'Password',
                      style: TextStyle(
                        color: darkText,
                        fontSize: 17,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: passwordController,
                      obscureText: obscurePassword,
                      decoration: fieldDecoration(
                        hint: 'Enter password',
                        icon: Icons.lock_outline,
                        suffixIcon: IconButton(
                          icon: Icon(
                            obscurePassword
                                ? Icons.visibility_off_outlined
                                : Icons.visibility_outlined,
                          ),
                          onPressed: () {
                            setState(() {
                              obscurePassword = !obscurePassword;
                            });
                          },
                        ),
                      ),
                    ),

                    if (isLogin) ...[
                      const SizedBox(height: 10),
                      Align(
                        alignment: Alignment.centerRight,
                        child: TextButton(
                          onPressed: forgotPassword,
                          child: const Text(
                            'Forgot Password?',
                            style: TextStyle(
                              color: primary,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ),
                    ],

                    const SizedBox(height: 18),

                    SizedBox(
                      width: double.infinity,
                      height: 62,
                      child: ElevatedButton(
                        onPressed: isLoading ? null : submitAuth,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: primary,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(22),
                          ),
                        ),
                        child: isLoading
                            ? const CircularProgressIndicator(
                                color: Colors.white,
                              )
                            : Text(
                                isLogin ? 'Login' : 'Register',
                                style: const TextStyle(
                                  fontSize: 22,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                      ),
                    ),

                    if (!isLogin) ...[
                      const SizedBox(height: 14),
                      const Text(
                        'Only @graduate.utm.my emails can register for this app.',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: greyText, height: 1.4),
                      ),
                    ],
                  ],
                ),
              ),

              const SizedBox(height: 30),
            ],
          ),
        ),
      ),
    );
  }
}
