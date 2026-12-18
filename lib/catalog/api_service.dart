import 'dart:async';
import 'dart:convert';
import 'package:http/http.dart' as http;

import '../core/models.dart';

class ApiService {
  static const String _baseUrl =
      'https://raw.githubusercontent.com/adiirgimbayevv/iOS-App-Development/main/api/products.json';

  Future<List<Product>> fetchProducts() async {
    try {
      final uri = Uri.parse(
        '$_baseUrl?t=${DateTime.now().millisecondsSinceEpoch}',
      );
      final response = await http
          .get(uri)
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

  Future<Product> fetchProductById(String id) async {
    final products = await fetchProducts();
    for (final product in products) {
      if (product.id == id) {
        return product;
      }
    }
    throw Exception('Product #$id not found (404)');
  }
}
