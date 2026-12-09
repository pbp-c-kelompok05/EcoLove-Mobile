import 'dart:async';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

class AuthService {
  static const String baseUrl =
      'https://qanita-syafika-ecolove.pws.cs.ui.ac.id/api/v1/users';

  /// Batas waktu standar untuk semua request jaringan.
  static const Duration timeout = Duration(seconds: 15);

  static Future<Map<String, String>> getAuthHeaders() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('auth_token') ?? '';

    return {
      'Content-Type': 'application/json',
      if (token.isNotEmpty) 'Authorization': 'Token $token',
    };
  }

  static Future<bool> isLoggedIn() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('auth_token');

    return token != null && token.isNotEmpty;
  }

  static Future<void> logout() async {
    final prefs = await SharedPreferences.getInstance();
    final headers = await getAuthHeaders();

    try {
      await http
          .post(Uri.parse('$baseUrl/logout/'), headers: headers)
          .timeout(timeout);
    } catch (_) {
    } finally {
      await prefs.remove('auth_token');
      await prefs.remove('username');
      await prefs.remove('email');
    }
  }
}