import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:placepin_app/services/supabase_service.dart';
import 'package:placepin_app/services/shared_prefs_service.dart';

class AuthService {
  final client = SupabaseService().client;

  // Register
  Future<String?> register({
    required String username,
    required String fullName,
    required String password,
  }) async {
    // Cek username sudah ada
    final existing = await client
        .from('profiles')
        .select('username')
        .eq('username', username)
        .maybeSingle();

    if (existing != null) {
      return 'Username sudah digunakan';
    }

    final fakeEmail = '$username@placepin.local';

    try {
      final response = await client.auth.signUp(
        email: fakeEmail,
        password: password,
        data: {'username': username, 'full_name': fullName},
      );

      if (response.user != null) {
        // PERBAIKAN: Ganti insert jadi upsert untuk hindari duplicate pkey error
        await client.from('profiles').upsert({
          'id': response.user!.id,
          'username': username,
          'full_name': fullName,
          'created_at': DateTime.now().toIso8601String(),
          'last_username_change': DateTime.now().toIso8601String(),
        }, onConflict: 'id');  // Ini kunci fix duplicate

        await SharedPrefsService().setLoggedIn(true);
        return null; // sukses
      }
      return 'Registrasi gagal (tidak ada user dibuat)';
    } on AuthException catch (e) {
      return e.message;
    } catch (e) {
      return 'Registrasi gagal: $e';
    }
  }

  // Login & Logout tetap sama
  Future<String?> login({
    required String username,
    required String password,
  }) async {
    final profile = await client
        .from('profiles')
        .select('id')
        .eq('username', username)
        .maybeSingle();

    if (profile == null) {
      return 'Username tidak ditemukan';
    }

    final fakeEmail = '$username@placepin.local';

    try {
      final response = await client.auth.signInWithPassword(
        email: fakeEmail,
        password: password,
      );

      if (response.user != null) {
        await SharedPrefsService().setLoggedIn(true);
        return null;
      }
      return 'Login gagal (tidak ada user)';
    } on AuthException catch (e) {
      return e.message;
    } catch (e) {
      return 'Login gagal: $e';
    }
  }

  Future<void> logout() async {
    await client.auth.signOut();
    await SharedPrefsService().setLoggedIn(false);
  }
}