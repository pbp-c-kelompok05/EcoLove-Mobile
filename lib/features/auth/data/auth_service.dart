import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

class AuthService {
  // Ganti ke URL PWS kelompokmu saat build APK release, contoh:
  // static const String baseUrl = 'https://ecolove-c01.pbp.cs.ui.ac.id/api/v1/users';
  static const String baseUrl = 'http://10.0.2.2:8000/api/v1/users';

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
      // Tetap hapus sesi lokal meski server tidak terjangkau
    } finally {
      await prefs.remove('auth_token');
      await prefs.remove('username');
      await prefs.remove('email');
    }
  }
}