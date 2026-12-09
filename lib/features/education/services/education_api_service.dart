import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/education_model.dart';

class EducationAuthStatus {
  final bool authenticated;
  final String username;
  final bool isSuperuser;
  final bool canManage;

  const EducationAuthStatus({
    this.authenticated = false,
    this.username = '',
    this.isSuperuser = false,
    this.canManage = false,
  });

  factory EducationAuthStatus.fromJson(Map<String, dynamic> json) {
    return EducationAuthStatus(
      authenticated: json['authenticated'] == true,
      username: json['username']?.toString() ?? '',
      isSuperuser: json['is_superuser'] == true,
      canManage: json['can_manage'] == true,
    );
  }
}

class EducationApiException implements Exception {
  final String message;
  final int? statusCode;

  const EducationApiException(this.message, {this.statusCode});

  @override
  String toString() => message;
}

class EducationApiService {
  static const String _rawBaseUrl = String.fromEnvironment(
    'API_URL',
    defaultValue: 'https://qanita-syafika-ecolove.pws.cs.ui.ac.id',
  );

  static String get baseUrl =>
      _rawBaseUrl.trim().replaceAll(RegExp(r'/+$'), '');

  static String? resolveMediaUrl(String? raw) {
    if (raw == null || raw.trim().isEmpty) return null;
    final trimmed = raw.trim();
    if (trimmed.startsWith('http://') || trimmed.startsWith('https://')) {
      return trimmed;
    }
    final normalized = trimmed.startsWith('/') ? trimmed : '/$trimmed';
    return '$baseUrl$normalized';
  }

  static Future<Map<String, String>> _buildHeaders(
    CookieRequest request, {
    bool jsonBody = false,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('auth_token') ?? '';

    final headers = <String, String>{
      'Accept': 'application/json',
      ...request.headers,
    };
    if (token.isNotEmpty) {
      headers['Authorization'] = 'Token $token';
    }
    if (jsonBody) {
      headers['Content-Type'] = 'application/json';
    }
    final csrfCookie = request.cookies['csrftoken'];
    if (csrfCookie != null && csrfCookie.value.isNotEmpty) {
      headers['X-CSRFToken'] = csrfCookie.value;
      headers['Referer'] = '$baseUrl/';
    }
    return headers;
  }

  static String _extractError(http.Response response, String fallback) {
    try {
      final decoded = jsonDecode(response.body);
      if (decoded is Map<String, dynamic>) {
        if (decoded['detail'] != null) {
          return decoded['detail'].toString();
        }
        if (decoded['error'] != null) {
          return decoded['error'].toString();
        }
        for (final entry in decoded.entries) {
          final val = entry.value;
          if (val is List && val.isNotEmpty) {
            return '${entry.key}: ${val.first}';
          }
          if (val is String && val.isNotEmpty) {
            return val;
          }
        }
      }
    } catch (_) {
      // Ignore non-JSON error bodies
    }
    return fallback;
  }

  static Future<EducationAuthStatus> fetchAuthStatus(
    CookieRequest request,
  ) async {
    try {
      final uri = Uri.parse('$baseUrl/api/v1/events/me/');
      final response = await http.get(
        uri,
        headers: await _buildHeaders(request),
      );
      if (response.statusCode == 200) {
        final decoded = jsonDecode(response.body);
        if (decoded is Map<String, dynamic>) {
          return EducationAuthStatus.fromJson(decoded);
        }
      }
    } catch (_) {
      // Fall back to local token state if /me/ is unavailable
    }

    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('auth_token') ?? '';
    final username = prefs.getString('username') ?? '';
    return EducationAuthStatus(
      authenticated: token.isNotEmpty || request.loggedIn,
      username: username,
    );
  }

  static Future<List<EducationArticle>> fetchArticles(
    CookieRequest request, {
    String query = '',
    String category = '',
  }) async {
    final params = <String, String>{};
    if (query.trim().isNotEmpty) params['q'] = query.trim();
    if (category.isNotEmpty && category != 'all') params['category'] = category;

    final uri = Uri.parse('$baseUrl/api/v1/education/').replace(
      queryParameters: params.isEmpty ? null : params,
    );

    final response = await http.get(
      uri,
      headers: await _buildHeaders(request),
    );
    if (response.statusCode != 200) {
      throw EducationApiException(
        _extractError(response, 'Gagal memuat artikel edukasi dari server.'),
        statusCode: response.statusCode,
      );
    }

    final decoded = jsonDecode(response.body);
    if (decoded is! List) {
      throw const EducationApiException('Format respons artikel tidak valid.');
    }

    return decoded
        .whereType<Map<String, dynamic>>()
        .map(EducationArticle.fromJson)
        .toList();
  }

  static Future<EducationArticle> fetchArticleDetail(
    CookieRequest request,
    String articleId,
  ) async {
    final uri = Uri.parse('$baseUrl/api/v1/education/$articleId/');
    final response = await http.get(
      uri,
      headers: await _buildHeaders(request),
    );
    if (response.statusCode != 200) {
      throw EducationApiException(
        _extractError(response, 'Gagal memuat detail artikel.'),
        statusCode: response.statusCode,
      );
    }

    final decoded = jsonDecode(response.body);
    if (decoded is! Map<String, dynamic>) {
      throw const EducationApiException('Format detail artikel tidak valid.');
    }
    return EducationArticle.fromJson(decoded);
  }

  static Future<EducationArticle> createArticle(
    CookieRequest request,
    Map<String, dynamic> payload,
  ) async {
    final uri = Uri.parse('$baseUrl/api/v1/education/');
    final response = await http.post(
      uri,
      headers: await _buildHeaders(request, jsonBody: true),
      body: jsonEncode(payload),
    );

    if (response.statusCode == 401 || response.statusCode == 403) {
      throw const EducationApiException(
        'Hanya akun admin/editor yang dapat menulis artikel.',
        statusCode: 403,
      );
    }
    if (response.statusCode != 201) {
      throw EducationApiException(
        _extractError(response, 'Gagal membuat artikel baru.'),
        statusCode: response.statusCode,
      );
    }

    final decoded = jsonDecode(response.body);
    if (decoded is! Map<String, dynamic>) {
      throw const EducationApiException('Format respons artikel tidak valid.');
    }
    return EducationArticle.fromJson(decoded);
  }

  static Future<EducationArticle> updateArticle(
    CookieRequest request,
    String articleId,
    Map<String, dynamic> payload,
  ) async {
    final uri = Uri.parse('$baseUrl/api/v1/education/$articleId/');
    final response = await http.patch(
      uri,
      headers: await _buildHeaders(request, jsonBody: true),
      body: jsonEncode(payload),
    );

    if (response.statusCode == 401 || response.statusCode == 403) {
      throw const EducationApiException(
        'Hanya akun admin/editor yang dapat mengubah artikel.',
        statusCode: 403,
      );
    }
    if (response.statusCode != 200) {
      throw EducationApiException(
        _extractError(response, 'Gagal memperbarui artikel.'),
        statusCode: response.statusCode,
      );
    }

    final decoded = jsonDecode(response.body);
    if (decoded is! Map<String, dynamic>) {
      throw const EducationApiException('Format respons artikel tidak valid.');
    }
    return EducationArticle.fromJson(decoded);
  }

  static Future<void> deleteArticle(
    CookieRequest request,
    String articleId,
  ) async {
    final uri = Uri.parse('$baseUrl/api/v1/education/$articleId/');
    final response = await http.delete(
      uri,
      headers: await _buildHeaders(request),
    );

    if (response.statusCode == 401 || response.statusCode == 403) {
      throw const EducationApiException(
        'Hanya akun admin/editor yang dapat menghapus artikel.',
        statusCode: 403,
      );
    }
    if (response.statusCode != 204 && response.statusCode != 200) {
      throw EducationApiException(
        _extractError(response, 'Gagal menghapus artikel.'),
        statusCode: response.statusCode,
      );
    }
  }
}
