import 'dart:async';
import 'dart:convert';
import 'package:http/http.dart' as http;

import '../core/models.dart';

class ApiService {
  static const String _baseUrl =
      'https://dummyjson.com/products/category/sports-accessories';

  Future<List<Product>> fetchProducts() async {
    try {
      final response = await http
          .get(Uri.parse(_baseUrl))
          .timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        final Map<String, dynamic> decoded =
            jsonDecode(response.body) as Map<String, dynamic>;
        final List<dynamic> productsJson =
            decoded['products'] as List<dynamic>? ?? [];
        return productsJson
            .map((item) => Product.fromJson(item as Map<String, dynamic>))
            .toList();
      } else if (response.statusCode == 404) {
        throw Exception('Products not found (404)');
      } else if (response.statusCode >= 500) {
        throw Exception('Server error (${response.statusCode}). Try again later.');
      } else {
        throw Exception('Unexpected error: HTTP ${response.statusCode}');
      }
    } on TimeoutException {
      throw Exception('Connection timed out (10s). Check your internet.');
    } catch (e) {
      throw Exception('Network error: Unable to reach server.');
    }
  }
}
