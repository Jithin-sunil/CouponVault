import 'dart:async';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:shop_app/homepage.dart';
import 'package:shop_app/login.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _fadeAnimation;

  @override
  void initState() {
    super.initState();

    // 1. Setup Animation
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    );
    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(_controller);
    _controller.forward();

    // 2. Navigation Logic after 3 seconds
    Timer(const Duration(seconds: 5), () {
      _checkAuthAndNavigate();
    });
  }

  void _checkAuthAndNavigate() {
    // Check if user session exists
    User? user = FirebaseAuth.instance.currentUser;

    if (!mounted) return;

    if (user != null) {
      // Already logged in -> Dashboard
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (context) => const HomePage()),
      );
    } else {
      // Not logged in -> Login Screen
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (context) => const LoginPage()),
      );
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    const Color brandColor = Color(0xFF009ADE);

    return Scaffold(
      backgroundColor: Colors.white,
      body: FadeTransition(
        opacity: _fadeAnimation,
        child: Stack(
          children: [
            // --- TOP HEADER (From your poster) ---
            Positioned(
              top: MediaQuery.of(context).padding.top + 40,
              left: 0,
              right: 0,
              child: Column(
                children: [
                  Text(
                    "The Merchants' Association",
                    style: GoogleFonts.poppins(
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                      color: Colors.black54,
                    ),
                  ),
                  Text(
                    "Muvattupuzha",
                    style: GoogleFonts.poppins(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: brandColor,
                      letterSpacing: 0.5,
                    ),
                  ),
                ],
              ),
            ),

            // --- CENTER BRANDING ---
            Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  // Logo Container
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: brandColor.withOpacity(0.05),
                      shape: BoxShape.circle,
                    ),
                    child: Image.asset(
                      'assets/logo.png', // Ensure this file is in your assets folder
                      height: 100,
                      errorBuilder: (context, error, stackTrace) =>
                          const Icon(Icons.store, size: 80, color: brandColor),
                    ),
                  ),
                  const SizedBox(height: 24),
                  // App Name
                  Text(
                    "CouponVault",
                    style: GoogleFonts.exo2(
                      fontSize: 36,
                      fontWeight: FontWeight.bold,
                      color: brandColor,
                      letterSpacing: -1,
                    ),
                  ),
                  const SizedBox(height: 12),
                  // Malayalam Event Text from your Poster
                  Text(
                    "പ്ലാറ്റിനം ജൂബിലി വ്യാപാര മേള",
                    textAlign: TextAlign.center,
                    style: GoogleFonts.hindVadodara(
                      fontSize: 18,
                      fontWeight: FontWeight.w600,
                      color: Colors.black87,
                    ),
                  ),
                ],
              ),
            ),

            // --- BOTTOM LOADING INDICATOR ---
            Positioned(
              bottom: 60,
              left: 0,
              right: 0,
              child: Column(
                children: [
                  const SizedBox(
                    width: 30,
                    height: 30,
                    child: CircularProgressIndicator(
                      strokeWidth: 3,
                      color: brandColor,
                    ),
                  ),
                  const SizedBox(height: 20),
                  Text(
                    "MANAGE • TRACK • GROW",
                    style: GoogleFonts.poppins(
                      color: Colors.grey.shade400,
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 2,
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
}
