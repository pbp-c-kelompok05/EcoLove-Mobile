import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../auth/data/auth_service.dart';
import '../models/order_model.dart';

class PaymentService {
  static String get baseUrl {
    final authUrl = AuthService.baseUrl;
    final serverUrl = authUrl.replaceFirst('/api/v1/users', '');

    return '$serverUrl/api/v1/payments';
  }

  // Retrieve paid purchases
  Future<List<Order>> getMyPurchases() async {
    final headers = await AuthService.getAuthHeaders();

    final response = await http.get(
      Uri.parse('$baseUrl/my-purchases/'),
      headers: Map<String, String>.from(headers),
    );

    if (response.statusCode == 200) {
      return orderFromJson(response.body);
    }

    throw Exception(_getErrorMessage(response));
  }

  // Check whether an item has a pending order
  Future<Map<String, dynamic>> getPendingOrder(String itemId) async {
    final headers = await AuthService.getAuthHeaders();

    final response = await http.get(
      Uri.parse('$baseUrl/pending/$itemId/'),
      headers: Map<String, String>.from(headers),
    );

    if (response.statusCode == 200) {
      return jsonDecode(response.body) as Map<String, dynamic>;
    }

    throw Exception(_getErrorMessage(response));
  }

  // Create or resume a Midtrans payment
  Future<Map<String, dynamic>> createPayment(String itemId) async {
    final headers = await AuthService.getAuthHeaders();

    final response = await http.post(
      Uri.parse('$baseUrl/pay/$itemId/'),
      headers: Map<String, String>.from(headers),
    );

    if (response.statusCode == 200 || response.statusCode == 201) {
      return jsonDecode(response.body) as Map<String, dynamic>;
    }

    throw Exception(_getErrorMessage(response));
  }

  // Synchronize payment status with Django
  Future<Order> syncPaymentStatus(String orderId) async {
    final headers = await AuthService.getAuthHeaders();

    final response = await http.get(
      Uri.parse('$baseUrl/status/$orderId/'),
      headers: Map<String, String>.from(headers),
    );

    if (response.statusCode == 200) {
      return Order.fromJson(jsonDecode(response.body) as Map<String, dynamic>);
    }

    throw Exception(_getErrorMessage(response));
  }

  // Handle API error responses
  String _getErrorMessage(http.Response response) {
    try {
      final data = jsonDecode(response.body);

      if (data is Map<String, dynamic>) {
        return data['message']?.toString() ??
            data['detail']?.toString() ??
            'Request failed (${response.statusCode}).';
      }
    } catch (_) {
      // Response is not valid JSON
    }

    return 'Request failed (${response.statusCode}).';
  }
}
