import 'dart:convert';
import 'dart:io';

void main() async {
  final dir = Directory('lib/l10n');
  final files = dir.listSync().where((f) => f.path.endsWith('.arb')).toList();

  final Map<String, String> newKeys = {
    "brands": "Brands",
    "exploreProductsFrom": "Explore products from",
    "shopNow": "Shop Now",
    "popularCategories": "Popular Categories",
    "recommendedProducts": "Recommended Products",
    "letsBeginShopping": "Let's begin your Sadhana Cart shopping",
    "getFirstOrderDiscount": "Get ₹50 OFF on your first order!",
    "loginToShop": "Login to Shop",
    "detecting": "Detecting..."
  };

  for (var file in files) {
    if (file is File) {
      final content = await file.readAsString();
      final map = json.decode(content) as Map<String, dynamic>;
      
      bool changed = false;
      for (var entry in newKeys.entries) {
        if (!map.containsKey(entry.key)) {
          map[entry.key] = entry.value;
          changed = true;
        }
      }

      if (changed) {
        const encoder = JsonEncoder.withIndent('  ');
        await file.writeAsString(encoder.convert(map));
        print('Updated ${file.path}');
      }
    }
  }
}
