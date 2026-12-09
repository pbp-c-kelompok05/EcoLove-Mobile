import 'dart:convert';

import 'package:ecolove/config.dart';
import 'package:ecolove/features/auth/data/auth_service.dart';
import 'package:ecolove/features/reviews/utils/models.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

class ApiException implements Exception {
  const ApiException(this.statusCode, this.message);

  final int statusCode;
  final String message;

  @override
  String toString() => 'ApiException($statusCode): $message';
}

class ReviewApiClient {
  static final String baseUrl = apiBaseUrl;
  static Future<SharedPreferences> get prefs => SharedPreferences.getInstance();

  static Uri _uri(String path) => Uri.parse('$baseUrl$path');

  static Future<Map<String, String>> _buildHeaders() async {
    final token = (await prefs).getString('auth_token') ?? '';
    return {
      'Accept': 'application/json',
      'Content-Type': 'application/json; charset=UTF-8',
      if (await AuthService.isLoggedIn() && token.isNotEmpty)
        'Authorization': 'Token $token',
    };
  }

  static Future<http.Response> _act(
    String method,
    Uri url, {
    Map<String, String>? headers,
    Object? body,
    Encoding? encoding,
  }) {
    switch (method) {
      case "DELETE":
        return http.delete(url, headers: headers, body: body, encoding: encoding);
      case "GET":
        return http.get(url, headers: headers);
      case "HEAD":
        return http.head(url, headers: headers);
      case "PATCH":
        return http.patch(url, headers: headers, body: body, encoding: encoding);
      case "POST":
        return http.post(url, headers: headers, body: body, encoding: encoding);
      case "PUT":
        return http.put(url, headers: headers, body: body, encoding: encoding);
      default:
        throw Exception('Unsupported HTTP method: $method');
    }
  }

  static Future<List<Review>> list({required String itemId}) async {
    final response = await _act(
      "GET",
      _uri('reviews/reviews/$itemId/list/'),
      headers: await _buildHeaders(),
    );
    _ensureSuccess(response);

    final decoded = jsonDecode(response.body) as List<dynamic>;
    return decoded
        .map((item) => Review.fromJson(item as Map<String, dynamic>))
        .toList();
  }

  static Future<Review> create({
    required String itemId,
    required Review review,
  }) async {
    final response = await _act(
      "POST",
      _uri('reviews/reviews/$itemId/list/'),
      headers: await _buildHeaders(),
      body: jsonEncode({
        'text': review.text,
        'rating': review.rating,
      }),
    );
    _ensureSuccess(response);

    final decoded = jsonDecode(response.body) as Map<String, dynamic>;
    return Review.fromJson(decoded);
  }

  static Future<Review> detail({
    required Review review,
    String method = "PATCH",
  }) async {
    final response = await _act(
      method,
      _uri('reviews/reviews/${review.id}/detail/'),
      headers: await _buildHeaders(),
      body: method == "GET" || method == "HEAD"
          ? null
          : jsonEncode({
              'text': review.text,
              'rating': review.rating,
            }),
    );
    _ensureSuccess(response);

    final decoded = jsonDecode(response.body) as Map<String, dynamic>;
    return Review.fromJson(decoded);
  }

  static Future<void> delete(Review review) async {
    final response = await _act(
      "DELETE",
      _uri('reviews/reviews/${review.id}/detail/'),
      headers: await _buildHeaders(),
    );
    _ensureSuccess(response);
  }

  static Future<Review> like(Review review) async {
    final response = await _act(
      "POST",
      _uri('reviews/reviews/${review.id}/like/'),
      headers: await _buildHeaders(),
    );
    _ensureSuccess(response);

    final decoded = jsonDecode(response.body) as Map<String, dynamic>;
    return Review.fromJson(decoded);
  }

  static Future<Review> dislike(Review review) async {
    final response = await _act(
      "POST",
      _uri('reviews/reviews/${review.id}/dislike/'),
      headers: await _buildHeaders(),
    );
    _ensureSuccess(response);

    final decoded = jsonDecode(response.body) as Map<String, dynamic>;
    return Review.fromJson(decoded);
  }

  static void _ensureSuccess(http.Response response) {
    if (response.statusCode >= 200 && response.statusCode < 300) {
      return;
    }
    throw ApiException(response.statusCode, response.body);
  }
}
