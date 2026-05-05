import 'package:sadhana_cart/core/common model/product/product_model.dart';

const bool kSearchDebug = false;

class SearchHelper {
  // Optimization: Pre-allocate or use 1D arrays to avoid matrix overhead
  static int _levenshteinDistance(String s1, String s2) {
    if (s1 == s2) return 0;
    if (s1.isEmpty) return s2.length;
    if (s2.isEmpty) return s1.length;

    if (s1.length < s2.length) return _levenshteinDistance(s2, s1);

    final v0 = List<int>.generate(s2.length + 1, (i) => i);
    final v1 = List<int>.filled(s2.length + 1, 0);

    for (var i = 0; i < s1.length; i++) {
      v1[0] = i + 1;
      for (var j = 0; j < s2.length; j++) {
        final cost = (s1[i] == s2[j]) ? 0 : 1;
        v1[j + 1] = _min3(v1[j] + 1, v0[j + 1] + 1, v0[j] + cost);
      }
      for (var j = 0; j <= s2.length; j++) {
        v0[j] = v1[j];
      }
    }
    return v0[s2.length];
  }

  static int _min3(int a, int b, int c) {
    if (a < b) return a < c ? a : c;
    return b < c ? b : c;
  }

  /// Calculate similarity score (0.0 to 1.0)
  static double _similarity(String s1, String s2) {
    if (s1.isEmpty && s2.isEmpty) return 1.0;
    if (s1.isEmpty || s2.isEmpty) return 0.0;
    final dist = _levenshteinDistance(s1, s2);
    final maxLen = s1.length > s2.length ? s1.length : s2.length;
    return 1.0 - (dist / maxLen);
  }

  // Normalize text: lowercase, remove non-alphanumeric, collapse spaces
  static String normalize(String s) {
    if (s.isEmpty) return '';
    String result = s
        .toLowerCase()
        .replaceAll(RegExp(r"[^a-z0-9\s]"), ' ')
        .replaceAll(RegExp(r"\s+"), ' ')
        .trim();

    // Special handling for t-shirts to make singular/plural and spacing identical
    // e.g. "t-shirt", "t-shirts", "t shirt", "t shirts", "tshirt", "tshirts" -> "tshirt"
    if (result.contains('t shirt')) {
      result = result.replaceAll('t shirts', 'tshirt').replaceAll('t shirt', 'tshirt');
    }
    if (result.contains('tshirt')) {
      result = result.replaceAll('tshirts', 'tshirt');
    }

    return result;
  }

  static bool _matchesWithTypo(
    String query,
    String target, {
    double threshold = 0.82,
  }) {
    query = query.toLowerCase().trim();
    target = target.toLowerCase().trim();

    if (target.contains(query)) return true;

    if (target.startsWith(query)) return true;

    final queryWords = query
        .split(RegExp(r'\s+'))
        .where((w) => w.trim().length > 1)
        .toList();
    final targetWords = target
        .split(RegExp(r'\s+'))
        .where((w) => w.trim().isNotEmpty)
        .toList();

    if (queryWords.isEmpty) return false;

    for (final q in queryWords) {
      bool anyMatch = false;
      for (final t in targetWords) {
        final sim = _similarity(q, t);
        // Focus on exact word matching, prefixes, or high similarity (e.g. shirt/shirts)
        if (sim >= threshold || t.startsWith(q) || q.startsWith(t) || t.contains(q) || q.contains(t)) {
          anyMatch = true;
          break;
        }
      }
      if (!anyMatch) return false;
    }
    return true;
  }

  static List<String> getSuggestions(
    String query,
    List<ProductModel> allProducts, {
    int maxResults = 10,
    double threshold = 0.82,
    bool debug = false,
  }) {
    if (query.isEmpty || allProducts.isEmpty) return [];
    
    // Normalize query at the start to handle punctuation consistently (e.g. t-shirts -> t shirts)
    query = normalize(query);
    List<MapEntry<String, double>> scoredSuggestions = [];

    for (ProductModel product in allProducts) {
      String? name = normalize(product.name ?? '');
      String? category = normalize(product.category ?? '');
      String? subcategory = normalize(product.subcategory ?? '');
      String? brand = normalize(product.brand ?? '');

      // Combine all searchable fields
      String searchableText = '$name $category $subcategory $brand'.trim();

      if (searchableText.isEmpty) continue;

      // Calculate score
      double score = 0.0;

      // Strong boosts for exact or startsWith in name
      if (name == query) {
        score += 5.0; // exact full name
      } else if (name.startsWith(query)) {
        score += 3.0;
      } else if (name.contains(query)) {
        score += 2.0;
      } else if (_matchesWithTypo(query, name, threshold: threshold)) {
        score += (_similarity(query, name) * 1.8);
      }

      // Category/subcategory matches (weaker)
      if (category == query || subcategory == query) {
        score += 1.6;
      } else if (category.contains(query) || subcategory.contains(query)) {
        score += 0.9;
      }

      if (brand == query) {
        score += 1.0;
      } else if (brand.contains(query)) {
        score += 0.5;
      }

      if (product.searchkeywords != null) {
        for (dynamic keyword in product.searchkeywords!) {
          final kw = normalize(keyword.toString());
          if (kw == query) {
            score += 4.0; 
            break;
          } else if (kw.startsWith(query)) {
            score += 1.5;
            break;
          }
        }
      }

      if (score > 0) {
        String suggestion = product.name ?? '';
        if (suggestion.isNotEmpty &&
            !scoredSuggestions.any((e) => e.key == suggestion)) {
          scoredSuggestions.add(MapEntry(suggestion, score));
        }
      }
    }

    // Sort by score (highest first) and return top results
    scoredSuggestions.sort((a, b) => b.value.compareTo(a.value));

    // If top suggestion score is too low, return empty (avoid suggesting for gibberish)
    if (scoredSuggestions.isEmpty) return [];
    final topSugScore = scoredSuggestions.first.value;
    if (topSugScore <= 0.2) {
      // nothing meaningful matched
      return [];
    }


    // Keep only suggestions that are reasonably close to the top suggestion
    final cutoff = topSugScore * 0.2; // keep suggestions >=20% of top score
    final filteredSug = scoredSuggestions
        .where((e) => e.value >= cutoff)
        .take(maxResults)
        .map((e) => e.key)
        .toList();
    return filteredSug;
  }

  /// Filter products with typo tolerance
  static List<ProductModel> filterProducts(
    String query,
    List<ProductModel> allProducts, {
    double threshold = 0.82,
    bool debug = false,
  }) {
    if (query.isEmpty) return allProducts;
    if (allProducts.isEmpty) return [];

    // Normalize query at the start to handle punctuation consistently (e.g. t-shirts -> t shirts)
    query = normalize(query);

    // Detect gender intent for scoring boosts
    final qNorm = query; // already normalized above
    final qTokens = qNorm.split(RegExp(r"\s+")).where((t) => t.isNotEmpty).toList();
    final wantsMen = qTokens.any((t) => ['men', 'mens', 'man', 'male', 'menswear'].contains(t));
    final wantsWomen = qTokens.any((t) => ['women', 'womens', 'woman', 'female', 'ladies', 'womenswear'].contains(t));

    List<ProductModel> candidateProducts = allProducts;


    List<MapEntry<ProductModel, double>> scoredProducts = [];

    for (ProductModel product in candidateProducts) {
      String? name = normalize(product.name ?? '');
      String? category = normalize(product.category ?? '');
      String? subcategory = normalize(product.subcategory ?? '');
      String? brand = normalize(product.brand ?? '');

      double score = 0.0;

      // Gender/category boosts for explicit queries
      if (wantsMen) {
        final gender = (product.gender ?? '').toLowerCase();
        if (gender.contains('men') || gender.contains('male')) score += 3.0;
        if (category.contains('men') ||
            category.contains('male') ||
            category.contains('mens'))
          score += 2.0;
      }
      if (wantsWomen) {
        final gender = (product.gender ?? '').toLowerCase();
        if (gender.contains('women') || gender.contains('female')) score += 3.0;
        if (category.contains('women') ||
            category.contains('female') ||
            category.contains('womens'))
          score += 2.0;
      }

      // Name match (highest priority)
      if (name == query) {
        score += 10.0;
      } else if (name.startsWith(query)) {
        score += 6.0;
      } else if (name.contains(query)) {
        score += 5.0;
      } else if (_matchesWithTypo(query, name, threshold: threshold)) {
        score += _similarity(query, name) * 2.0;
      }

      // Category/subcategory
      if (category == query || subcategory == query) {
        score += 1.4;
      } else if (category.contains(query) || subcategory.contains(query)) {
        score += 0.8;
      }

      // Brand (High priority if searching for brand)
      if (brand == query) {
        score += 8.0; // Huge boost for exact brand match
      } else if (brand.startsWith(query)) {
        score += 4.0;
      } else if (brand.contains(query)) {
        score += 2.0;
      }

      // Search keywords (Highest priority, matching Vistaraa style)
      if (product.searchkeywords != null) {
        for (dynamic keyword in product.searchkeywords!) {
          String lowerKeyword = normalize(keyword.toString());
          if (lowerKeyword == query) {
            score += 4.0; // Reduced from 12.0 to prioritize name matches
            break;
          } else if (lowerKeyword.startsWith(query)) {
            score += 1.5;
            break;
          }
        }
      }

      // Special handling for "kurta" to prioritize Mens Kurta results
      if (query == 'kurta' || query == 'kurtas') {
        final lowerName = name.toLowerCase();
        final lowerCat = category.toLowerCase();
        final lowerSub = subcategory.toLowerCase();
        
        if (lowerName.contains('mens kurta') || 
            lowerCat.contains('mens kurta') || 
            lowerSub.contains('mens kurta') ||
            lowerName.contains('men kurta') ||
            lowerCat.contains('men kurta')) {
          score += 6.0; // Significant boost to bring Mens Kurtas to the top
        }
      }

      // Removed over-aggressive appliance penalty that relied on pre-filtering.
      // Instead, we rely on the strict token matching below.


      // Compute token coverage: how many query tokens matched at least one target token
      final qWords = query
          .split(RegExp(r'\s+'))
          .where((w) => w.trim().isNotEmpty)
          .toList();
      int matchedTokens = 0;
      if (qWords.isNotEmpty) {
        for (final q in qWords) {
          for (final t
              in (name +
                      ' ' +
                      category +
                      ' ' +
                      subcategory +
                      ' ' +
                      brand +
                      ' ' +
                      (product.searchkeywords ?? []).join(' '))
                  .split(RegExp(r'\s+'))) {
            final sim = _similarity(q, t);
            if (sim >= threshold || t.contains(q) || q.contains(t)) {
              matchedTokens++;
              break;
            }
          }
        }
      }

      if (score > 0 && (qWords.isEmpty || matchedTokens > 0)) {
        final coverage = qWords.isEmpty ? 1.0 : (matchedTokens / qWords.length);
        
        final finalScore = score * coverage; 
        
        // Lower threshold to ensure we don't return blank results for valid matches
        if (finalScore >= 0.1) {
          scoredProducts.add(MapEntry(product, finalScore));
        }
      }
    }

    // Sort by score and return
    scoredProducts.sort((a, b) => b.value.compareTo(a.value));

    if (scoredProducts.isEmpty) return [];
    final topScore = scoredProducts.first.value;

    // Keep only products that are within a relative threshold of the top score
    final prodCutoff = topScore * 0.18; 
    final filteredProducts = scoredProducts
        .where((e) => e.value >= prodCutoff)
        .map((e) => e.key)
        .toList();

    return filteredProducts;
  }
}
