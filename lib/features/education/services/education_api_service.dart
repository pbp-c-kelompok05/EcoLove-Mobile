import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:pbp_django_auth/pbp_django_auth.dart';

import '../models/education_model.dart';

class EducationApiException implements Exception {
  final String message;
  final int? statusCode;

  const EducationApiException(this.message, {this.statusCode});

  @override
  String toString() => message;
}

class EducationApiService {
  static const String baseUrl = 'https://qanita-syafika-ecolove.pws.cs.ui.ac.id';

  static String? resolveMediaUrl(String? raw) {
    if (raw == null || raw.trim().isEmpty) return null;
    final trimmed = raw.trim();
    if (trimmed.startsWith('http://') || trimmed.startsWith('https://')) {
      return trimmed;
    }
    final normalized = trimmed.startsWith('/') ? trimmed : '/$trimmed';
    return '$baseUrl$normalized';
  }

  static Map<String, String> _buildHeaders(CookieRequest request) {
    return <String, String>{
      'Accept': 'application/json',
      ...request.headers,
    };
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
      }
    } catch (_) {
      // Ignore non-JSON error bodies
    }
    return fallback;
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

    final response = await http.get(uri, headers: _buildHeaders(request));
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
    final response = await http.get(uri, headers: _buildHeaders(request));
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
}
