import 'dart:async';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'models.dart';
import 'sample_data.dart';

class ApiService {
  static const String _baseUrl = 'https://fakestoreapi.com/products';

  Future<List<Product>> fetchProducts() async {
    try {
      final response = await http
          .get(Uri.parse(_baseUrl))
          .timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        final List<dynamic> decoded = jsonDecode(response.body);
        if (decoded.isEmpty) return [];
        return List.generate(sampleProducts.length, (index) {
          final apiProduct = Product.fromJson(
            decoded[index % decoded.length] as Map<String, dynamic>,
          );
          final item = sampleProducts[index];
          return Product(
            id: item.id,
            title: item.title,
            price: item.price,
            description: item.description,
            category: item.category,
            imageUrl: item.imageUrl,
            rating: item.rating > 0 ? item.rating : apiProduct.rating,
            reviewCount: item.reviewCount > 0 ? item.reviewCount : apiProduct.reviewCount,
          );
        });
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
