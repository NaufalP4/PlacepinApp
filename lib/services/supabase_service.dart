import 'package:supabase_flutter/supabase_flutter.dart';

class SupabaseService {
  static final SupabaseService _instance = SupabaseService._internal();
  factory SupabaseService() => _instance;
  SupabaseService._internal();

  late final SupabaseClient client;

  Future<void> initialize() async {
    await Supabase.initialize(
      url: 'https://bxyiatinpcqovdmdxgwm.supabase.co',  // URL kamu
      anonKey: 'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6ImJ4eWlhdGlucGNxb3ZkbWR4Z3dtIiwicm9sZSI6ImFub24iLCJpYXQiOjE3NjcyMDMwNTcsImV4cCI6MjA4Mjc3OTA1N30.TPbdtcAqDGbJUYyH7DmR3d9t44AJVlLIVcm4iOmJNEo',  // Key kamu (ganti kalau error)
    );
    client = Supabase.instance.client;
  }

  User? get currentUser => client.auth.currentUser;
  String? get currentUserId => client.auth.currentUser?.id;
}