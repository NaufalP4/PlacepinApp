import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_staggered_grid_view/flutter_staggered_grid_view.dart';
import 'package:shimmer/shimmer.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:placepin_app/models/pin.dart';
import 'package:placepin_app/services/auth_service.dart';
import 'package:placepin_app/services/supabase_service.dart';
import 'package:placepin_app/services/shared_prefs_service.dart';
import 'package:placepin_app/screens/auth_checker.dart';
import 'package:placepin_app/main.dart';
import 'package:placepin_app/screens/detail_screen.dart';
import 'package:placepin_app/screens/edit_pin_screen.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  List<Pin> myPins = [];
  bool isLoading = true;
  Map<String, dynamic>? profile;

  final _fullNameCtrl = TextEditingController();
  final _usernameCtrl = TextEditingController();
  final _newPasswordCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _loadProfileAndPins();
  }

  Future<void> _loadProfileAndPins() async {
    setState(() => isLoading = true);
    final userId = SupabaseService().currentUserId;
    if (userId != null) {
      final prof = await SupabaseService().client.from('profiles').select().eq('id', userId).single();
      profile = prof;
      _fullNameCtrl.text = prof['full_name'] ?? '';
      _usernameCtrl.text = prof['username'] ?? '';

      final response = await SupabaseService().client
          .from('pins')
          .select()
          .eq('user_id', userId)
          .order('created_at', ascending: false);

      myPins = response.map((map) => Pin.fromMap(map)).toList();
    }
    setState(() => isLoading = false);
  }

  Future<void> _updateProfile() async {
    final userId = SupabaseService().currentUserId;
    if (userId == null) return;

    if (_usernameCtrl.text != profile!['username']) {
      final lastChange = profile!['last_username_change'] as String?;
      if (lastChange != null) {
        final lastDate = DateTime.parse(lastChange);
        if (DateTime.now().difference(lastDate).inDays < 90) {
          if (!mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Username')));
          return;
        }
      }
    }

    try {
      await SupabaseService().client.from('profiles').update({
        'full_name': _fullNameCtrl.text.trim(),
        'username': _usernameCtrl.text.trim(),
        if (_usernameCtrl.text != profile!['username']) 'last_username_change': DateTime.now().toIso8601String(),
      }).eq('id', userId);

      if (_newPasswordCtrl.text.isNotEmpty) {
        await SupabaseService().client.auth.updateUser(
          UserAttributes(password: _newPasswordCtrl.text),
        );
      }

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Profile updated!')));
      _loadProfileAndPins();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e')));
    }
  }

  Future<void> _toggleDarkMode(bool value) async {
    themeNotifier.value = value;
    await SharedPrefsService().setDarkMode(value);
  }

  Future<void> _deletePin(String pinId) async {
    await SupabaseService().client.from('pins').delete().eq('id', pinId);
    _loadProfileAndPins();
  }

  void _showPinOptions(Pin pin) {
    showModalBottomSheet(
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.edit),
              title: const Text('Edit Pin'),
              onTap: () {
                Navigator.pop(ctx);
                Navigator.push(context, MaterialPageRoute(builder: (_) => EditPinScreen(pin: pin)));
              },
            ),
            ListTile(
              leading: const Icon(Icons.delete, color: Colors.red),
              title: const Text('Delete Pin', style: TextStyle(color: Colors.red)),
              onTap: () {
                Navigator.pop(ctx);
                _deletePin(pin.id);
              },
            ),
            ListTile(
              leading: const Icon(Icons.cancel),
              title: const Text('Cancel'),
              onTap: () => Navigator.pop(ctx),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Profile')),
      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _loadProfileAndPins,
              child: ListView(
                children: [
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      children: [
                        CircleAvatar(radius: 50, child: Text(profile?['username']?[0].toUpperCase() ?? 'U')),
                        const SizedBox(height: 16),
                        Text(profile?['full_name'] ?? 'No Name', style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
                        Text('@${profile?['username'] ?? 'no_username'}', style: const TextStyle(fontSize: 16, color: Colors.grey)),
                        const SizedBox(height: 24),
                        TextField(controller: _fullNameCtrl, decoration: const InputDecoration(labelText: 'Full Name')),
                        const SizedBox(height: 16),
                        TextField(controller: _usernameCtrl, decoration: const InputDecoration(labelText: 'Username')),
                        const SizedBox(height: 16),
                        TextField(controller: _newPasswordCtrl, obscureText: true, decoration: const InputDecoration(labelText: 'New Password (kosongkan kalau tidak ubah)')),
                        const SizedBox(height: 16),
                        ElevatedButton(onPressed: _updateProfile, child: const Text('Update Profile')),
                        const SizedBox(height: 24),
                        SwitchListTile(title: const Text('Dark Mode'), value: themeNotifier.value, onChanged: _toggleDarkMode),
                        const SizedBox(height: 16),
                        ElevatedButton(
                          onPressed: () async {
                            await AuthService().logout();
                            if (!mounted) return;
                            Navigator.pushAndRemoveUntil(context, MaterialPageRoute(builder: (_) => const AuthChecker()), (route) => false);
                          },
                          child: const Text('Logout'),
                        ),
                        const Divider(height: 48),
                        const Text('My Pins', style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
                      ],
                    ),
                  ),
                  myPins.isEmpty
                      ? const Padding(padding: EdgeInsets.all(32), child: Center(child: Text('Belum ada pin')))
                      : MasonryGridView.count(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          crossAxisCount: 2,
                          mainAxisSpacing: 8,
                          crossAxisSpacing: 8,
                          padding: const EdgeInsets.all(8),
                          itemCount: myPins.length,
                          itemBuilder: (context, index) {
                            final pin = myPins[index];
                            return Stack(
                              children: [
                                GestureDetector(
                                  onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => DetailScreen(pin: pin))),
                                  child: ClipRRect(
                                    borderRadius: BorderRadius.circular(16),
                                    child: CachedNetworkImage(
                                      imageUrl: pin.imageUrl,
                                      fit: BoxFit.cover,
                                      placeholder: (_, __) => Shimmer.fromColors(
                                        baseColor: Colors.grey[300]!,
                                        highlightColor: Colors.grey[100]!,
                                        child: Container(color: Colors.grey[300]),
                                      ),
                                    ),
                                  ),
                                ),
                                Positioned(
                                  top: 8,
                                  right: 8,
                                  child: IconButton(
                                    icon: const Icon(Icons.more_vert, color: Colors.white, shadows: [Shadow(color: Colors.black, blurRadius: 10)]),
                                    onPressed: () => _showPinOptions(pin),  // Titik 3 menu
                                  ),
                                ),
                              ],
                            );
                          },
                        ),
                ],
              ),
            ),
    );
  }
}