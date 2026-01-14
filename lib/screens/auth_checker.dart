import 'package:flutter/material.dart';
import 'package:placepin_app/services/supabase_service.dart';
import 'package:placepin_app/services/shared_prefs_service.dart';
import 'package:placepin_app/screens/auth/login_screen.dart';
import 'package:placepin_app/screens/main_app.dart';  // Pastikan import ini ada

class AuthChecker extends StatefulWidget {
  const AuthChecker({super.key});

  @override
  State<AuthChecker> createState() => _AuthCheckerState();
}

class _AuthCheckerState extends State<AuthChecker> {
  @override
  void initState() {
    super.initState();
    // Delay check sampai setelah build selesai (biar aman dari error navigation)
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _checkLogin();
    });
  }

  Future<void> _checkLogin() async {
    final session = SupabaseService().client.auth.currentSession;

    if (!mounted) return;

    if (session != null && SharedPrefsService().isLoggedIn()) {
      // Langsung ke MainApp (bottom nav + home feed)
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => const MainApp()),
      );
    } else {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => const LoginScreen()),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            CircularProgressIndicator(),
            SizedBox(height: 24),
            Text('Checking authentication...'),
          ],
        ),
      ),
    );
  }
}