import 'package:adminapp/homepage.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

class AdminRegistration extends StatefulWidget {
  const AdminRegistration({super.key});

  @override
  State<AdminRegistration> createState() => _AdminRegistrationState();
}

class _AdminRegistrationState extends State<AdminRegistration> {
  final _formKey = GlobalKey<FormState>();

  // Controllers
  final TextEditingController nameController = TextEditingController();
  final TextEditingController emailController = TextEditingController();
  final TextEditingController passwordController = TextEditingController();

  bool obscureText = true;
  bool _isLoading = false;

  // --- VALIDATION STATE ---
  // Starts as disabled so fields don't show errors while the user is first typing
  AutovalidateMode _autoValidateMode = AutovalidateMode.disabled;

  // --- BRAND COLORS ---
  final Color _bgPrimary = Colors.white;
  final Color _textPrimary = Colors.black;
  final Color _brandColor = const Color(0xFF009ADE);
  final Color _iconColor = const Color(0xFF9E9E9E);

  @override
  void dispose() {
    nameController.dispose();
    emailController.dispose();
    passwordController.dispose();
    super.dispose();
  }

  Future<void> _handleRegistration() async {
    // 1. Unfocus keyboard
    FocusScope.of(context).unfocus();

    // 2. Enable validation mode now that the user has tried to submit
    setState(() {
      _autoValidateMode = AutovalidateMode.onUserInteraction;
    });

    // 3. Check form validity
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);

    try {
      // 4. Create Auth User
      UserCredential userCredential = await FirebaseAuth.instance
          .createUserWithEmailAndPassword(
            email: emailController.text.trim(),
            password: passwordController.text.trim(),
          );

      User? user = userCredential.user;

      if (user != null) {
        // 5. Store Data in Firestore
        final dbTask = FirebaseFirestore.instance
            .collection('admins')
            .doc(user.uid)
            .set({
              'uid': user.uid,
              'name': nameController.text.trim(),
              'email': emailController.text.trim(),
              'role': 'admin',
              'status': 'active',
              'createdAt': FieldValue.serverTimestamp(),
            });

        // 6. Update Firebase Display Name
        final nameTask = user.updateDisplayName(nameController.text.trim());

        await Future.wait([dbTask, nameTask]);

        if (!mounted) return;

        // 7. Success Feedback
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Admin Account Created Successfully'),
            backgroundColor: Colors.green,
            behavior: SnackBarBehavior.floating,
          ),
        );

        // 8. Navigate to Dashboard
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (_) => const AdminHomePage()),
        );
      }
    } on FirebaseAuthException catch (e) {
      String errorMessage = 'Registration failed';
      if (e.code == 'email-already-in-use')
        errorMessage = 'Email already registered';
      if (e.code == 'weak-password') errorMessage = 'Password is too weak';
      _showError(errorMessage);
    } catch (e) {
      _showError('An unexpected error occurred');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _showError(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        backgroundColor: Colors.redAccent,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final double horizontalPadding = size.width > 600 ? size.width * 0.2 : 32.0;

    return Scaffold(
      backgroundColor: _bgPrimary,
      appBar: AppBar(
        backgroundColor: _bgPrimary,
        elevation: 0,
        leading: IconButton(
          onPressed: () => Navigator.pop(context),
          icon: Icon(Icons.arrow_back_ios_new, color: _textPrimary, size: 20),
        ),
      ),
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            return SingleChildScrollView(
              padding: EdgeInsets.symmetric(horizontal: horizontalPadding),
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: constraints.maxHeight),
                child: IntrinsicHeight(
                  child: Form(
                    key: _formKey,
                    autovalidateMode:
                        _autoValidateMode, // Uses the dynamic state
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const SizedBox(height: 20),
                        Text(
                          'Add Admin',
                          style: GoogleFonts.poppins(
                            fontSize: 28,
                            fontWeight: FontWeight.bold,
                            color: _brandColor,
                          ),
                        ),
                        Text(
                          'Create a new administrative profile for CouponVault.',
                          style: GoogleFonts.poppins(
                            fontSize: 14,
                            fontWeight: FontWeight.w400,
                            color: Colors.grey[600],
                          ),
                        ),
                        const SizedBox(height: 40),

                        // --- FULL NAME FIELD ---
                        _buildLabel("Full Name"),
                        TextFormField(
                          controller: nameController,
                          cursorColor: _brandColor,
                          style: GoogleFonts.poppins(
                            color: _textPrimary,
                            fontSize: 15,
                          ),
                          decoration: _inputDecoration(
                            'Enter full name',
                            LucideIcons.user,
                          ),
                          textInputAction: TextInputAction.next,
                          validator: (val) =>
                              val!.trim().isEmpty ? 'Name is required' : null,
                        ),

                        const SizedBox(height: 24),

                        // --- EMAIL FIELD ---
                        _buildLabel("Email Address"),
                        TextFormField(
                          controller: emailController,
                          cursorColor: _brandColor,
                          keyboardType: TextInputType.emailAddress,
                          style: GoogleFonts.poppins(
                            color: _textPrimary,
                            fontSize: 15,
                          ),
                          decoration: _inputDecoration(
                            'admin@merchants.com',
                            LucideIcons.mail,
                          ),
                          textInputAction: TextInputAction.next,
                          validator: (val) {
                            if (val == null || val.isEmpty)
                              return 'Email is required';
                            if (!RegExp(r'\S+@\S+\.\S+').hasMatch(val))
                              return 'Enter a valid email';
                            return null;
                          },
                        ),

                        const SizedBox(height: 24),

                        // --- PASSWORD FIELD ---
                        _buildLabel("Secure Password"),
                        TextFormField(
                          controller: passwordController,
                          obscureText: obscureText,
                          cursorColor: _brandColor,
                          style: GoogleFonts.poppins(
                            color: _textPrimary,
                            fontSize: 15,
                          ),
                          decoration:
                              _inputDecoration(
                                'Min. 6 characters',
                                LucideIcons.lock,
                              ).copyWith(
                                suffixIcon: IconButton(
                                  icon: Icon(
                                    obscureText
                                        ? LucideIcons.eyeOff
                                        : LucideIcons.eye,
                                    color: _iconColor,
                                    size: 20,
                                  ),
                                  onPressed: () => setState(
                                    () => obscureText = !obscureText,
                                  ),
                                ),
                              ),
                          validator: (val) =>
                              val!.length < 6 ? 'Password too short' : null,
                          onFieldSubmitted: (_) => _handleRegistration(),
                        ),

                        const Spacer(),
                        const SizedBox(height: 40),

                        // --- ACTION BUTTON ---
                        SizedBox(
                          width: double.infinity,
                          height: 58,
                          child: ElevatedButton(
                            onPressed: _isLoading ? null : _handleRegistration,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: _brandColor,
                              foregroundColor: Colors.white,
                              elevation: 0,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(16),
                              ),
                            ),
                            child: _isLoading
                                ? const SizedBox(
                                    height: 24,
                                    width: 24,
                                    child: CircularProgressIndicator(
                                      color: Colors.white,
                                      strokeWidth: 2.5,
                                    ),
                                  )
                                : Text(
                                    'CREATE ADMIN ACCOUNT',
                                    style: GoogleFonts.poppins(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w600,
                                      letterSpacing: 1.1,
                                    ),
                                  ),
                          ),
                        ),
                        const SizedBox(height: 40),
                      ],
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildLabel(String text) {
    return Padding(
      padding: const EdgeInsets.only(left: 4, bottom: 8),
      child: Text(
        text,
        style: GoogleFonts.poppins(
          fontSize: 13,
          fontWeight: FontWeight.w600,
          color: Colors.grey[700],
        ),
      ),
    );
  }

  InputDecoration _inputDecoration(String hint, IconData icon) {
    return InputDecoration(
      hintText: hint,
      hintStyle: GoogleFonts.poppins(color: Colors.grey[400], fontSize: 14),
      prefixIcon: Icon(icon, color: _iconColor, size: 20),
      filled: true,
      fillColor: const Color(0xFFF8FAFC),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide.none,
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide.none,
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: _brandColor, width: 1.5),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Colors.redAccent, width: 1),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Colors.redAccent, width: 1.5),
      ),
      contentPadding: const EdgeInsets.symmetric(vertical: 18, horizontal: 16),
    );
  }
}
