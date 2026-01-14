import 'package:shared_preferences/shared_preferences.dart';

class SharedPrefsService {
  static final SharedPrefsService _instance = SharedPrefsService._internal();
  factory SharedPrefsService() => _instance;
  SharedPrefsService._internal();

  late SharedPreferences _prefs;

  Future<void> init() async {
    _prefs = await SharedPreferences.getInstance();
  }

  // Auto login
  Future<void> setLoggedIn(bool value) async => await _prefs.setBool('isLoggedIn', value);
  bool isLoggedIn() => _prefs.getBool('isLoggedIn') ?? false;

  // Dark mode (nanti)
  Future<void> setDarkMode(bool value) async => await _prefs.setBool('darkMode', value);
  bool isDarkMode() => _prefs.getBool('darkMode') ?? false;
}