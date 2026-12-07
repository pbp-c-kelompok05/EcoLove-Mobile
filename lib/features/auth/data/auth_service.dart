
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter/foundation.dart';

class AuthService {
  static String get baseUrl {
    if (kIsWeb) {
      // Chrome dan Microsoft Edge
      return 'http://127.0.0.1:8000/api/v1/users';
    }

    if (defaultTargetPlatform == TargetPlatform.android) {
      // Android Emulator
      return 'http://10.0.2.2:8000/api/v1/users';
    }

    // Windows Desktop, macOS, dan iOS Simulator
    return 'http://127.0.0.1:8000/api/v1/users';
  }

  static Future getAuthHeaders() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('auth_token') ?? '';

    return {
      'Content-Type': 'application/json',
      if (token.isNotEmpty) 'Authorization': 'Token $token',
    };
  }

  static Future isLoggedIn() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('auth_token');

    return token != null && token.isNotEmpty;
  }

  static Future logout() async {
    final prefs = await SharedPreferences.getInstance();
    final headers = await getAuthHeaders();

    try {
      await http.post(
        Uri.parse('$baseUrl/logout/'),
        headers: headers,
      );
    } catch (_) {
    } finally {
      await prefs.remove('auth_token');
      await prefs.remove('username');
      await prefs.remove('email');
    }
  }
}
