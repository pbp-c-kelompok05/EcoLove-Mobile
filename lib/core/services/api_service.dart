import 'dart:convert';
import 'package:http/http.dart' as http;
import '../config/api_config.dart';

class ApiService {
  Future<List<dynamic>> getItems() async {
    final url = Uri.parse(ApiConfig.itemsEndpoint);

    final response = await http.get(url);

    if (response.statusCode == 200) {
      return jsonDecode(response.body) as List<dynamic>;
    } else {
      throw Exception(
        'Failed to load items: ${response.statusCode}',
      );
    }
  }
}