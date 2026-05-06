import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:provider/provider.dart';
import '../providers/user_provider.dart';
import '../providers/doctor_provider.dart';
import 'home_screen.dart';
import 'login_screen.dart';
import 'doctor_home_screen.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  @override
  void initState() {
    super.initState();
    _checkAuth();
  }

  Future<void> _checkAuth() async {
    // Small visual delay so the splash shows briefly
    await Future.delayed(const Duration(milliseconds: 1500));
    if (!mounted) return;

    try {
      final user = FirebaseAuth.instance.currentUser;

      if (user == null) {
        _goTo(const LoginScreen());
        return;
      }

      // Use a timeout so a Firestore network issue never hangs the splash
      bool isDoctor = false;
      try {
        final doctorDoc = await FirebaseFirestore.instance
            .collection('doctors')
            .doc(user.uid)
            .get()
            .timeout(const Duration(seconds: 6));
        isDoctor = doctorDoc.exists;
      } catch (_) {
        // Firestore timed out or failed — fall back to login so the user
        // can retry rather than staring at a spinner forever.
        _goTo(const LoginScreen());
        return;
      }

      if (!mounted) return;

      if (isDoctor) {
        final provider = Provider.of<DoctorProvider>(context, listen: false);
        provider.setUser(user);
        try {
          await provider.loadDoctorData();
        } catch (_) {
          // Non-fatal: profile will reload on the home screen
        }
        _goTo(const DoctorHomeScreen());
      } else {
        final provider = Provider.of<UserProvider>(context, listen: false);
        provider.setUser(user);
        try {
          await provider.loadUserData();
        } catch (_) {
          // Non-fatal: profile will reload on the home screen
        }
        _goTo(const HomeScreen());
      }
    } catch (e) {
      // Catch-all safety net — always navigate somewhere
      if (mounted) _goTo(const LoginScreen());
    }
  }

  void _goTo(Widget screen) {
    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (_) => screen),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFE8785A),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 100,
              height: 100,
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.25),
                borderRadius: BorderRadius.circular(28),
              ),
              child: const Icon(Icons.favorite, color: Colors.white, size: 56),
            ),
            const SizedBox(height: 20),
            const Text(
              'MamaCare',
              style: TextStyle(
                color: Colors.white,
                fontSize: 32,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Your pregnancy companion',
              style: TextStyle(
                color: Colors.white.withOpacity(0.85),
                fontSize: 16,
              ),
            ),
            const SizedBox(height: 40),
            const CircularProgressIndicator(color: Colors.white),
          ],
        ),
      ),
    );
  }
}
