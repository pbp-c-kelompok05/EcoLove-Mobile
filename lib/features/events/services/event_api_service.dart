import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/event_model.dart';

class EventAuthStatus {
  final bool authenticated;
  final String username;
  final bool isSuperuser;
  final bool canManage;

  const EventAuthStatus({
    this.authenticated = false,
    this.username = '',
    this.isSuperuser = false,
    this.canManage = false,
  });

  factory EventAuthStatus.fromJson(Map<String, dynamic> json) {
    return EventAuthStatus(
      authenticated: json['authenticated'] == true,
      username: json['username']?.toString() ?? '',
      isSuperuser: json['is_superuser'] == true,
      canManage: json['can_manage'] == true,
    );
  }
}

class EventApiException implements Exception {
  final String message;
  final int? statusCode;

  const EventApiException(this.message, {this.statusCode});

  @override
  String toString() => message;
}

class EventApiService {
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

  static Future<EventAuthStatus> fetchAuthStatus(CookieRequest request) async {
    try {
      final uri = Uri.parse('$baseUrl/api/v1/events/me/');
      final response = await http.get(
        uri,
        headers: await _buildHeaders(request),
      );
      if (response.statusCode == 200) {
        final decoded = jsonDecode(response.body);
        if (decoded is Map<String, dynamic>) {
          return EventAuthStatus.fromJson(decoded);
        }
      }
    } catch (_) {
      // Fall back to local token state if /me/ is unavailable
    }

    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('auth_token') ?? '';
    final username = prefs.getString('username') ?? '';
    return EventAuthStatus(
      authenticated: token.isNotEmpty || request.loggedIn,
      username: username,
    );
  }

  static Future<List<EventItem>> fetchEvents(
    CookieRequest request, {
    String query = '',
    String category = '',
    String status = '',
  }) async {
    final params = <String, String>{};
    if (query.trim().isNotEmpty) params['q'] = query.trim();
    if (category.isNotEmpty && category != 'all') params['category'] = category;
    if (status.isNotEmpty && status != 'all') params['status'] = status;

    final uri = Uri.parse('$baseUrl/api/v1/events/').replace(
      queryParameters: params.isEmpty ? null : params,
    );

    final response = await http.get(
      uri,
      headers: await _buildHeaders(request),
    );
    if (response.statusCode != 200) {
      throw EventApiException(
        _extractError(response, 'Gagal memuat daftar event dari server.'),
        statusCode: response.statusCode,
      );
    }

    final decoded = jsonDecode(response.body);
    if (decoded is! List) {
      throw const EventApiException('Format respons event tidak valid.');
    }

    return decoded
        .whereType<Map<String, dynamic>>()
        .map(EventItem.fromJson)
        .toList();
  }

  static Future<EventItem> fetchEventDetail(
    CookieRequest request,
    String eventId,
  ) async {
    final uri = Uri.parse('$baseUrl/api/v1/events/$eventId/');
    final response = await http.get(
      uri,
      headers: await _buildHeaders(request),
    );
    if (response.statusCode != 200) {
      throw EventApiException(
        _extractError(response, 'Gagal memuat detail event.'),
        statusCode: response.statusCode,
      );
    }
    final decoded = jsonDecode(response.body);
    if (decoded is! Map<String, dynamic>) {
      throw const EventApiException('Format detail event tidak valid.');
    }
    return EventItem.fromJson(decoded);
  }

  static Future<EventItem> createEvent(
    CookieRequest request,
    Map<String, dynamic> payload,
  ) async {
    final uri = Uri.parse('$baseUrl/api/v1/events/');
    final response = await http.post(
      uri,
      headers: await _buildHeaders(request, jsonBody: true),
      body: jsonEncode(payload),
    );

    if (response.statusCode == 401 || response.statusCode == 403) {
      throw const EventApiException(
        'Hanya akun admin/editor yang dapat membuat event.',
        statusCode: 403,
      );
    }
    if (response.statusCode != 201) {
      throw EventApiException(
        _extractError(response, 'Gagal membuat event baru.'),
        statusCode: response.statusCode,
      );
    }

    final decoded = jsonDecode(response.body);
    if (decoded is! Map<String, dynamic>) {
      throw const EventApiException('Format respons event tidak valid.');
    }
    return EventItem.fromJson(decoded);
  }

  static Future<EventItem> updateEvent(
    CookieRequest request,
    String eventId,
    Map<String, dynamic> payload,
  ) async {
    final uri = Uri.parse('$baseUrl/api/v1/events/$eventId/');
    final response = await http.patch(
      uri,
      headers: await _buildHeaders(request, jsonBody: true),
      body: jsonEncode(payload),
    );

    if (response.statusCode == 401 || response.statusCode == 403) {
      throw const EventApiException(
        'Hanya akun admin/editor yang dapat mengubah event.',
        statusCode: 403,
      );
    }
    if (response.statusCode != 200) {
      throw EventApiException(
        _extractError(response, 'Gagal memperbarui event.'),
        statusCode: response.statusCode,
      );
    }

    final decoded = jsonDecode(response.body);
    if (decoded is! Map<String, dynamic>) {
      throw const EventApiException('Format respons event tidak valid.');
    }
    return EventItem.fromJson(decoded);
  }

  static Future<void> deleteEvent(
    CookieRequest request,
    String eventId,
  ) async {
    final uri = Uri.parse('$baseUrl/api/v1/events/$eventId/');
    final response = await http.delete(
      uri,
      headers: await _buildHeaders(request),
    );

    if (response.statusCode == 401 || response.statusCode == 403) {
      throw const EventApiException(
        'Hanya akun admin/editor yang dapat menghapus event.',
        statusCode: 403,
      );
    }
    if (response.statusCode != 204 && response.statusCode != 200) {
      throw EventApiException(
        _extractError(response, 'Gagal menghapus event.'),
        statusCode: response.statusCode,
      );
    }
  }

  static Future<EventItem> toggleParticipate(
    CookieRequest request,
    String eventId,
  ) async {
    final uri = Uri.parse('$baseUrl/api/v1/events/$eventId/participate/');
    final response = await http.post(
      uri,
      headers: await _buildHeaders(request, jsonBody: true),
      body: jsonEncode(<String, dynamic>{}),
    );

    if (response.statusCode == 401 || response.statusCode == 403) {
      throw const EventApiException(
        'Silakan login terlebih dahulu untuk mendaftar event.',
        statusCode: 403,
      );
    }
    if (response.statusCode != 200) {
      throw EventApiException(
        _extractError(response, 'Gagal memperbarui pendaftaran event.'),
        statusCode: response.statusCode,
      );
    }

    final decoded = jsonDecode(response.body);
    if (decoded is! Map<String, dynamic>) {
      throw const EventApiException('Format respons pendaftaran tidak valid.');
    }
    return EventItem.fromJson(decoded);
  }

  static Future<List<EventCommentItem>> fetchComments(
    CookieRequest request,
    String eventId,
  ) async {
    final uri = Uri.parse('$baseUrl/api/v1/events/$eventId/comments/');
    final response = await http.get(
      uri,
      headers: await _buildHeaders(request),
    );
    if (response.statusCode != 200) {
      throw EventApiException(
        _extractError(response, 'Gagal memuat komentar event.'),
        statusCode: response.statusCode,
      );
    }

    final decoded = jsonDecode(response.body);
    if (decoded is! List) {
      throw const EventApiException('Format komentar event tidak valid.');
    }

    return decoded
        .whereType<Map<String, dynamic>>()
        .map(EventCommentItem.fromJson)
        .toList();
  }

  static Future<EventCommentItem> postComment(
    CookieRequest request,
    String eventId,
    String body,
  ) async {
    final uri = Uri.parse('$baseUrl/api/v1/events/$eventId/comments/');
    final response = await http.post(
      uri,
      headers: await _buildHeaders(request, jsonBody: true),
      body: jsonEncode({'body': body}),
    );

    if (response.statusCode == 401 || response.statusCode == 403) {
      throw const EventApiException(
        'Silakan login terlebih dahulu untuk mengirim komentar.',
        statusCode: 403,
      );
    }
    if (response.statusCode != 201) {
      throw EventApiException(
        _extractError(response, 'Gagal mengirim komentar.'),
        statusCode: response.statusCode,
      );
    }

    final decoded = jsonDecode(response.body);
    if (decoded is! Map<String, dynamic>) {
      throw const EventApiException('Format respons komentar tidak valid.');
    }
    return EventCommentItem.fromJson(decoded);
  }

  static Future<void> deleteComment(
    CookieRequest request,
    String commentId,
  ) async {
    final uri = Uri.parse('$baseUrl/api/v1/events/comments/$commentId/');
    final response = await http.delete(
      uri,
      headers: await _buildHeaders(request),
    );

    if (response.statusCode == 401 || response.statusCode == 403) {
      throw EventApiException(
        _extractError(response, 'Anda hanya boleh menghapus komentar sendiri.'),
        statusCode: response.statusCode,
      );
    }
    if (response.statusCode != 204 && response.statusCode != 200) {
      throw EventApiException(
        _extractError(response, 'Gagal menghapus komentar.'),
        statusCode: response.statusCode,
      );
    }
  }
}
