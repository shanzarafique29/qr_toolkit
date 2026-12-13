import 'dart:convert';
import 'package:http/http.dart' as http;

class ProductInfo {
  const ProductInfo({
    required this.name,
    required this.brand,
    required this.quantity,
    required this.imageUrl,
    required this.ingredients,
    required this.nutriScore,
  });

  final String name;
  final String brand;
  final String quantity;
  final String? imageUrl;
  final List<String> ingredients;
  final String? nutriScore; // 'a' to 'e'
}

/// Looks up a barcode in the free Open Food Facts database.
class ProductService {
  final _cache = <String, ProductInfo?>{};

  Future<ProductInfo?> fetch(String barcode) async {
    if (_cache.containsKey(barcode)) return _cache[barcode];

    try {
      final uri = Uri.https(
        'world.openfoodfacts.org',
        '/api/v2/product/$barcode.json',
        {
          'fields':
              'product_name,brands,quantity,image_front_small_url,ingredients_text,nutriscore_grade',
        },
      );
      // Open Food Facts asks apps to send a User-Agent.
      final res = await http
          .get(uri, headers: {'User-Agent': 'QRToolkit/1.0 (Flutter app)'})
          .timeout(const Duration(seconds: 8));
      if (res.statusCode != 200) return null;

      final data = jsonDecode(res.body) as Map<String, dynamic>;
      if (data['status'] != 1) {
        _cache[barcode] = null;
        return null;
      }

      final p = data['product'] as Map<String, dynamic>;
      final ingredientsText = (p['ingredients_text'] as String?) ?? '';
      final grade = (p['nutriscore_grade'] as String?)?.toLowerCase();

      final info = ProductInfo(
        name: ((p['product_name'] as String?) ?? '').trim().isEmpty
            ? 'Unnamed product'
            : (p['product_name'] as String).trim(),
        brand: ((p['brands'] as String?) ?? '').split(',').first.trim(),
        quantity: (p['quantity'] as String?) ?? '',
        imageUrl: p['image_front_small_url'] as String?,
        ingredients: ingredientsText
            .split(',')
            .map((e) => e.trim())
            .where((e) => e.isNotEmpty)
            .take(8)
            .toList(),
        nutriScore: (grade != null && 'abcde'.contains(grade)) ? grade : null,
      );
      _cache[barcode] = info;
      return info;
    } catch (_) {
      return null; // offline or timeout: do not cache
    }
  }
}