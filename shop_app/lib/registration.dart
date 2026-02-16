import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:shop_app/homepage.dart';
import 'package:shop_app/login.dart';

class ShopRegistration extends StatefulWidget {
  const ShopRegistration({super.key});

  @override
  State<ShopRegistration> createState() => _ShopRegistrationState();
}

class _ShopRegistrationState extends State<ShopRegistration> {
  final _formKey = GlobalKey<FormState>();

  // Controllers
  final TextEditingController nameController = TextEditingController();
  final TextEditingController shopNameController = TextEditingController();
  final TextEditingController emailController = TextEditingController();
  final TextEditingController passwordController = TextEditingController();
  final TextEditingController contactController = TextEditingController();

  bool obscureText = true;
  bool _isLoading = false;
  bool _isAccepted = false; // Track terms acceptance

  AutovalidateMode _validateMode = AutovalidateMode.disabled;
  String? selectedShopType;

  // --- BRAND COLORS ---
  final Color _brandColor = const Color(0xFF009ADE);
  final Color _bgPrimary = Colors.white;
  final Color _inputBg = const Color(0xFFF5F7F9);
  final Color _iconColor = const Color(0xFF9E9E9E);

  @override
  void dispose() {
    nameController.dispose();
    shopNameController.dispose();
    emailController.dispose();
    passwordController.dispose();
    contactController.dispose();
    super.dispose();
  }

  // --- FULL VALIDATION LOGIC ---

  String? _validateFullName(String? value) {
    if (value == null || value.isEmpty) return "Owner Name is required";
    if (value.length < 2) return "Name must be at least 2 letters";
    // Regex: First letter Capital, only letters and spaces allowed
    if (!RegExp(r'^[A-Z][a-zA-Z\s]*$').hasMatch(value)) {
      return "Start with Capital (only letters & spaces allowed)";
    }
    return null;
  }

  String? _validateShopName(String? value) {
    if (value == null || value.isEmpty) return "Shop Name is required";
    if (value.length < 2) return "Shop name must be at least 2 characters";
    // Regex: First letter Capital, allows letters, spaces, and '&'
    if (!RegExp(r'^[A-Z][a-zA-Z\s&]*$').hasMatch(value)) {
      return "Start with Capital (letters, spaces & '&' only)";
    }
    return null;
  }

  String? _validateEmail(String? value) {
    if (value == null || value.isEmpty) return "Email is required";
    if (!RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$').hasMatch(value)) {
      return "Enter a valid email ID";
    }
    return null;
  }

  String? _validatePhone(String? value) {
    if (value == null || value.isEmpty) return "Contact Number is required";
    if (!RegExp(r'^\d{10}$').hasMatch(value)) {
      return "Enter a valid 10-digit number";
    }
    return null;
  }

  // --- TERMS & CONDITIONS DIALOG ---
  void _showTermsDialog() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        height: MediaQuery.of(context).size.height * 0.7,
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.grey[300],
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 20),
            Text(
              "Terms & Conditions",
              style: GoogleFonts.poppins(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 20),
            Expanded(
              child: ListView(
                children: [
                  _termsSection(
                    "1. Business Registration",
                    "By registering, you confirm you are a verified merchant under the Merchants' Association Muvattupuzha.",
                  ),
                  _termsSection(
                    "2. Data Privacy",
                    "CouponVault stores your shop data securely for inventory management and sales analytics.",
                  ),
                  _termsSection(
                    "3. Usage Rules",
                    "You agree not to use this platform for any fraudulent coupon distribution or unauthorized data access.",
                  ),
                  _termsSection(
                    "4. Account Responsibility",
                    "You are responsible for all activities occurring under your shop credentials.",
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton(
                onPressed: () => Navigator.pop(context),
                child: const Text("I Understand"),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _termsSection(String title, String body) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: GoogleFonts.poppins(
              fontWeight: FontWeight.w600,
              fontSize: 14,
              color: _brandColor,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            body,
            style: GoogleFonts.poppins(
              fontSize: 13,
              color: Colors.grey[700],
              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _handleRegistration() async {
    FocusScope.of(context).unfocus();

    setState(() => _validateMode = AutovalidateMode.onUserInteraction);

    if (!_formKey.currentState!.validate()) return;

    if (!_isAccepted) {
      _showError('Please accept the Terms and Conditions to proceed');
      return;
    }

    setState(() => _isLoading = true);

    try {
      UserCredential userCredential = await FirebaseAuth.instance
          .createUserWithEmailAndPassword(
            email: emailController.text.trim(),
            password: passwordController.text.trim(),
          );

      User? user = userCredential.user;

      if (user != null) {
        final dbTask = FirebaseFirestore.instance
            .collection('shop')
            .doc(user.uid)
            .set({
              'uid': user.uid,
              'owner_name': nameController.text.trim(),
              'shop_name': shopNameController.text.trim(),
              'email': emailController.text.trim(),
              'shop_type': selectedShopType, // Kept shoptype here
              'contact': contactController.text.trim(),
              'role': 'shop_owner',
              'status': 'pending',
              'createdAt': FieldValue.serverTimestamp(),
            });

        final nameTask = user.updateDisplayName(shopNameController.text.trim());

        await Future.wait([dbTask, nameTask]);

        if (!mounted) return;

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Registration Successful! Welcome.'),
            backgroundColor: Colors.green,
            behavior: SnackBarBehavior.floating,
          ),
        );

        Navigator.pushAndRemoveUntil(
          context,
          MaterialPageRoute(builder: (_) => const HomePage()),
          (route) => false,
        );
      }
    } on FirebaseAuthException catch (e) {
      _showError(e.message ?? 'Registration failed');
    } catch (e) {
      _showError('An unexpected error occurred');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _showError(String msg) {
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
    return Scaffold(
      backgroundColor: _bgPrimary,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Form(
            key: _formKey,
            autovalidateMode: _validateMode,
            child: Column(
              children: [
                const SizedBox(height: 40),
                Container(
                  height: 100,
                  width: 100,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.05),
                        blurRadius: 20,
                      ),
                    ],
                  ),
                  child: Image.asset(
                    'assets/logo.png',
                    errorBuilder: (c, e, s) =>
                        Icon(LucideIcons.store, size: 50, color: _brandColor),
                  ),
                ),
                const SizedBox(height: 20),
                Text(
                  'CouponVault Registration',
                  style: GoogleFonts.poppins(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 30),

                // Owner Name
                _buildTextField(
                  controller: nameController,
                  label: 'Owner Full Name',
                  icon: LucideIcons.user,
                  validator: _validateFullName,
                ),
                const SizedBox(height: 16),
                
                // Shop Name
                _buildTextField(
                  controller: shopNameController,
                  label: 'Shop Name',
                  icon: LucideIcons.store,
                  validator: _validateShopName,
                ),
                const SizedBox(height: 16),

                // Shop Type Selection (Logic remains unchanged)
                _buildShopTypeDropdown(),
                const SizedBox(height: 16),

                // Contact
                _buildTextField(
                  controller: contactController,
                  label: 'Contact Number',
                  icon: LucideIcons.phone,
                  inputType: TextInputType.phone,
                  validator: _validatePhone,
                ),
                const SizedBox(height: 16),

                // Email
                _buildTextField(
                  controller: emailController,
                  label: 'Email Address',
                  icon: LucideIcons.mail,
                  inputType: TextInputType.emailAddress,
                  validator: _validateEmail,
                ),
                const SizedBox(height: 16),

                // Password
                _buildPasswordField(),
                const SizedBox(height: 20),

                Row(
                  children: [
                    SizedBox(
                      height: 24,
                      width: 24,
                      child: Checkbox(
                        value: _isAccepted,
                        activeColor: _brandColor,
                        onChanged: (v) => setState(() => _isAccepted = v!),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: GestureDetector(
                        onTap: _showTermsDialog,
                        child: RichText(
                          text: TextSpan(
                            style: GoogleFonts.poppins(
                              color: Colors.grey[600],
                              fontSize: 12,
                            ),
                            children: [
                              const TextSpan(text: "I agree to the "),
                              TextSpan(
                                text: "Terms and Conditions",
                                style: TextStyle(
                                  color: _brandColor,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const TextSpan(text: " of CouponVault."),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 30),
                SizedBox(
                  width: double.infinity,
                  height: 56,
                  child: ElevatedButton(
                    onPressed: _isLoading ? null : _handleRegistration,
                    child: _isLoading
                        ? const SizedBox(
                            height: 24,
                            width: 24,
                            child: CircularProgressIndicator(
                                color: Colors.white, strokeWidth: 2),
                          )
                        : const Text('REGISTER SHOP'),
                  ),
                ),
                const SizedBox(height: 24),
                GestureDetector(
                  onTap: () => Navigator.pushReplacement(
                    context,
                    MaterialPageRoute(builder: (_) => const LoginPage()),
                  ),
                  child: Text(
                    'Already registered? Login Now',
                    style: GoogleFonts.poppins(
                      color: _brandColor,
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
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
  }

  // Built as a standard TextField builder with validator param
  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    TextInputType inputType = TextInputType.text,
    String? Function(String?)? validator,
  }) {
    return TextFormField(
      controller: controller,
      keyboardType: inputType,
      decoration: _inputDecoration(label, icon),
      validator: validator,
    );
  }

  // Shop type dropdown maintained here
  Widget _buildShopTypeDropdown() {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance.collection('types').snapshots(),
      builder: (context, snapshot) {
        List<DropdownMenuItem<String>> typeItems = [];
        if (snapshot.hasData) {
          for (var doc in snapshot.data!.docs) {
            String name = doc['type_name'];
            typeItems.add(DropdownMenuItem(value: name, child: Text(name)));
          }
        }
        return DropdownButtonFormField<String>(
          value: selectedShopType,
          decoration: _inputDecoration("Select Shop Type", LucideIcons.tag),
          items: typeItems,
          onChanged: (val) => setState(() => selectedShopType = val),
          validator: (v) => v == null ? "Please select shop type" : null,
        );
      },
    );
  }

  Widget _buildPasswordField() {
    return TextFormField(
      controller: passwordController,
      obscureText: obscureText,
      decoration: _inputDecoration('Password', LucideIcons.lock).copyWith(
        suffixIcon: IconButton(
          icon: Icon(
            obscureText ? LucideIcons.eyeOff : LucideIcons.eye,
            color: _iconColor,
            size: 20,
          ),
          onPressed: () => setState(() => obscureText = !obscureText),
        ),
      ),
      validator: (v) => (v == null || v.length < 6) ? 'Min 6 characters' : null,
    );
  }

  InputDecoration _inputDecoration(String label, IconData icon) {
    return InputDecoration(
      labelText: label,
      prefixIcon: Icon(icon, color: _iconColor, size: 20),
      filled: true,
      fillColor: _inputBg,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide.none,
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: _brandColor, width: 1.5),
      ),
    );
  }
}