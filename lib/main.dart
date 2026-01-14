import 'package:flutter/material.dart';
import 'package:placepin_app/services/supabase_service.dart';
import 'package:placepin_app/services/shared_prefs_service.dart';
import 'package:placepin_app/screens/auth_checker.dart';

final ValueNotifier<bool> themeNotifier = ValueNotifier(false);  // Tambah ini global

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SupabaseService().initialize();
  await SharedPrefsService().init();
  themeNotifier.value = SharedPrefsService().isDarkMode();  // Load initial
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: themeNotifier,
      builder: (_, isDark, __) {
        return MaterialApp(
          title: 'PlacePin',
          debugShowCheckedModeBanner: false,
          theme: ThemeData(
            useMaterial3: true,
            colorSchemeSeed: Colors.deepPurple,
            brightness: Brightness.light,
          ),
          darkTheme: ThemeData(
            useMaterial3: true,
            colorSchemeSeed: Colors.deepPurple,
            brightness: Brightness.dark,
          ),
          themeMode: isDark ? ThemeMode.dark : ThemeMode.light,
          home: const AuthChecker(),
        );
      },
    );
  }
}