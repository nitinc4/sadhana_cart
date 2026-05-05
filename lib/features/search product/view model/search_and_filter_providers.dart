import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sadhana_cart/core/common model/product/product_model.dart';
import 'package:sadhana_cart/core/common model/brand/brand_model.dart';
import 'package:sadhana_cart/core/common services/product/product_service.dart';
import 'package:sadhana_cart/core/disposable/disposable.dart';
import 'package:sadhana_cart/core/helper/search_helper.dart';
import 'package:sadhana_cart/features/search product/model/product_filter.dart';
import 'package:sadhana_cart/features/search product/view model/filter_product_notifier.dart';
import 'package:sadhana_cart/core/common repo/product/product_notifier.dart';
import 'package:sadhana_cart/core/common repo/brand/brand_notifier.dart';
import 'package:sadhana_cart/core/services/algolia/algolia_providers.dart';

// ─────────────────────────────────────────────
// BASIC SEARCH STATE
// ─────────────────────────────────────────────

/// The committed query (set when user presses Search / taps suggestion).
final searchQueryProvider =
    StateProvider.autoDispose<String>((ref) => '');

final searchOverlayDismissProvider =
    StateProvider.autoDispose<bool>((ref) => false);

// ─────────────────────────────────────────────
// SORT ORDER
// ─────────────────────────────────────────────

enum SortOrder {
  relevance,
  priceLowHigh,
  priceHighLow,
  topRated,
  newest,
}

extension SortOrderLabel on SortOrder {
  String get label {
    switch (this) {
      case SortOrder.relevance:
        return 'Relevance';
      case SortOrder.priceLowHigh:
        return 'Price: Low to High';
      case SortOrder.priceHighLow:
        return 'Price: High to Low';
      case SortOrder.topRated:
        return 'Top Rated';
      case SortOrder.newest:
        return 'Newest First';
    }
  }
}

final searchSortOrderProvider =
    StateProvider.autoDispose<SortOrder>((ref) => SortOrder.relevance);

// ─────────────────────────────────────────────
// FAST REMOTE SEARCH
// ─────────────────────────────────────────────

// Global cache for expensive remote search results
final _remoteSearchCache = <String, List<ProductModel>>{};

final fastSearchProvider = FutureProvider.autoDispose
    .family<List<ProductModel>, String>((ref, query) async {
  final q = SearchHelper.normalize(query);
  if (q.isEmpty) return [];

  // 1) Memory Cache Check
  if (_remoteSearchCache.containsKey(q)) return _remoteSearchCache[q]!;

  // 2) Try Algolia (Top Priority)
  final algoliaService = ref.read(algoliaServiceProvider);
  if (algoliaService.isInitialized) {
    try {
      final algoliaResults = await algoliaService.searchProducts(q);
      if (algoliaResults.isNotEmpty) {
        _remoteSearchCache[q] = algoliaResults;
        return algoliaResults;
      }
    } catch (_) {}
  }

  // 3) Targeted Firestore Search (using searchkeywords like Vistaraa)
  try {
    final firebase = FirebaseFirestore.instance.collection('products');
    
    // Split query into words
    final words = q.split(' ').where((w) => w.length > 1).toList();
    final primaryTerm = words.isNotEmpty ? words.first : q;

    // Expand search to include singular/plural variations for better coverage
    final searchTerms = [primaryTerm];
    if (primaryTerm == 'tshirt') {
      searchTerms.addAll(['t-shirt', 't shirt', 'shirt', 'shirts']);
    } else if (primaryTerm.endsWith('s') && primaryTerm.length > 3) {
      searchTerms.add(primaryTerm.substring(0, primaryTerm.length - 1));
    } else if (!primaryTerm.endsWith('s') && primaryTerm.length > 3) {
      searchTerms.add('${primaryTerm}s');
    }

    // Use arrayContainsAny to match any of the variations in searchkeywords
    final querySnapshot = await firebase
        .where('searchkeywords', arrayContainsAny: searchTerms.take(10).toList())
        .limit(80)
        .get();

    final products = ProductService.safeMapDocsToProducts(querySnapshot.docs);
    
    // Final client-side pass for multi-word queries
    final filtered = SearchHelper.filterProducts(q, products).toList();
    
    _remoteSearchCache[q] = filtered;
    return filtered;
  } catch (_) {
    return [];
  }
});

// ─────────────────────────────────────────────
// FIRESTORE FILTER SEARCH (filter-only mode)
// ─────────────────────────────────────────────

/// Fetches products from Firestore that match the filter.
/// Used when there is NO text query but filters ARE applied.
final firestoreFilteredProductsProvider = FutureProvider.autoDispose
    .family<List<ProductModel>, ProductFilter>((ref, filter) async {
  if (filter.isEmpty) return [];

  try {
    Query query =
        FirebaseFirestore.instance.collection('products');

    // Apply Firestore-supported equality filters
    if (filter.category != null && filter.category!.isNotEmpty) {
      query = query.where('category', isEqualTo: filter.category!.toLowerCase());
    }
    if (filter.gender != null && filter.gender!.isNotEmpty) {
      query = query.where('gender', isEqualTo: filter.gender);
    }
    if (filter.brand != null && filter.brand!.isNotEmpty) {
      query = query.where('brand', isEqualTo: filter.brand);
    }

    // Price filters — Firestore allows one range field
    // If only price filter is active add it; otherwise do it client-side
    final hasOtherEqualityFilters = filter.category != null ||
        filter.gender != null ||
        filter.brand != null;

    if (!hasOtherEqualityFilters) {
      if (filter.minPrice != null) {
        query = query.where('offerprice',
            isGreaterThanOrEqualTo: filter.minPrice!.toDouble());
      }
      if (filter.maxPrice != null) {
        query =
            query.where('offerprice', isLessThanOrEqualTo: filter.maxPrice!.toDouble());
      }
    }

    query = query.limit(200);

    final snapshot = await query.get();
    List<ProductModel> products =
        ProductService.safeMapDocsToProducts(snapshot.docs);

    // Apply remaining filters client-side (price when equality filters exist, size, rating)
    products = applyFilter(products, filter);

    return products;
  } catch (e) {
    // Fallback: scan a large sample
    try {
      final snapshot = await FirebaseFirestore.instance
          .collection('products')
          .limit(300)
          .get();
      List<ProductModel> products =
          ProductService.safeMapDocsToProducts(snapshot.docs);
      return applyFilter(products, filter);
    } catch (_) {
      return [];
    }
  }
});

// ─────────────────────────────────────────────
// LOCAL FILTER LOGIC
// ─────────────────────────────────────────────

List<ProductModel> applyFilter(
  List<ProductModel> products,
  ProductFilter filter,
) {
  var list = products;

  if (filter.category != null && filter.category!.isNotEmpty) {
    final cat = filter.category!.toLowerCase();
    list = list
        .where((p) => (p.category ?? '').toLowerCase() == cat)
        .toList();
  }

  if (filter.gender != null && filter.gender!.isNotEmpty) {
    final gender = filter.gender!.toLowerCase();
    list = list
        .where((p) => (p.gender ?? '').toLowerCase() == gender)
        .toList();
  }

  if (filter.brand != null && filter.brand!.isNotEmpty) {
    final brand = filter.brand!.toLowerCase();
    list = list
        .where((p) => (p.brand ?? '').toLowerCase() == brand)
        .toList();
  }

  if (filter.size != null && filter.size!.isNotEmpty) {
    final size = filter.size!.toLowerCase();
    list = list.where((p) {
      if (p.sizeoptions != null) {
        for (final s in p.sizeoptions!) {
          if (s.toString().toLowerCase() == size) return true;
        }
      }
      if (p.sizevariants != null) {
        for (final v in p.sizevariants!) {
          if (v.size.toLowerCase() == size) return true;
        }
      }
      return false;
    }).toList();
  }

  if (filter.minRating != null && filter.minRating! > 0) {
    list = list.where((p) {
      final rating = p.rating ?? 0.0;
      return rating >= filter.minRating!;
    }).toList();
  }

  final minP = filter.minPrice?.toDouble();
  final maxP = filter.maxPrice?.toDouble();

  if (minP != null || maxP != null) {
    list = list.where((p) {
      final price = (p.offerprice ?? p.price ?? 0).toDouble();
      if (minP != null && price < minP) return false;
      if (maxP != null && price > maxP) return false;
      return true;
    }).toList();
  }

  return list;
}

// ─────────────────────────────────────────────
// SORT LOGIC
// ─────────────────────────────────────────────

List<ProductModel> applySortOrder(
  List<ProductModel> products,
  SortOrder order,
) {
  final list = [...products];
  switch (order) {
    case SortOrder.relevance:
      return list; // already ranked by search score
    case SortOrder.priceLowHigh:
      list.sort((a, b) {
        final pa = (a.offerprice ?? a.price ?? 0).toDouble();
        final pb = (b.offerprice ?? b.price ?? 0).toDouble();
        return pa.compareTo(pb);
      });
      return list;
    case SortOrder.priceHighLow:
      list.sort((a, b) {
        final pa = (a.offerprice ?? a.price ?? 0).toDouble();
        final pb = (b.offerprice ?? b.price ?? 0).toDouble();
        return pb.compareTo(pa);
      });
      return list;
    case SortOrder.topRated:
      list.sort((a, b) {
        final ra = (a.rating ?? 0.0);
        final rb = (b.rating ?? 0.0);
        return rb.compareTo(ra);
      });
      return list;
    case SortOrder.newest:
      // Newest by product id (lexicographic desc)
      list.sort((a, b) =>
          (b.productid ?? '').compareTo(a.productid ?? ''));
      return list;
  }
}

// ─────────────────────────────────────────────
// MAIN SEARCH + FILTER + SORT PROVIDER
// ─────────────────────────────────────────────

final searchAndFilterResultsProvider =
    FutureProvider.autoDispose<List<ProductModel>>((ref) async {
    final rawQuery = ref.watch(searchQueryProvider);
    final query = SearchHelper.normalize(rawQuery);
  final filter = ref.watch(productFilterProvider);
  final isFilterApplied = ref.watch(isFilterAppliedProvider);
  final sortOrder = ref.watch(searchSortOrderProvider);

  // ── MODE 1: No query, no filter → return empty (landing page shows) ──────
  if (query.isEmpty && !isFilterApplied) {
    return [];
  }

  // ── BRAND DETECTION ──
  // If the query contains a brand name, we automatically apply that brand filter.
  final brandList = ref.watch(brandProvider);
  BrandModel? detectedBrand;
  String cleanedQuery = query;

  for (final b in brandList) {
    final bName = b.name.toLowerCase().trim();
    if (query == bName) {
      detectedBrand = b;
      cleanedQuery = "";
      break;
    } else if (query.contains(bName)) {
      // Check if it's a standalone word to avoid partial matches like 'Adidas' in 'AdidasShoes'
      final regex = RegExp('\\b${RegExp.escape(bName)}\\b');
      if (regex.hasMatch(query)) {
        detectedBrand = b;
        cleanedQuery = query.replaceAll(regex, "").trim().replaceAll(RegExp(r'\s+'), ' ');
        break;
      }
    }
  }

  if (detectedBrand != null && !isFilterApplied) {
    // We found a brand! Filter by this brand specifically.
    final firebase = FirebaseFirestore.instance.collection('products');
    Query brandQuery = firebase.where('brand', isEqualTo: detectedBrand.name);
    
    // If there's remaining text (e.g. "shoes"), filter those brand products by that text.
    final brandSnap = await brandQuery.limit(150).get();
    List<ProductModel> results = ProductService.safeMapDocsToProducts(brandSnap.docs);
    
    if (cleanedQuery.isNotEmpty) {
      results = SearchHelper.filterProducts(cleanedQuery, results).toList();
    }
    
    return applySortOrder(results, sortOrder);
  }

  // ── MODE 2: Filter-only (no text query) ──────────────────────────────────
  if (query.isEmpty && isFilterApplied) {
    // Fetch from Firestore using filter; fall back to local if Firestore empty
    List<ProductModel> results =
        await ref.watch(firestoreFilteredProductsProvider(filter).future);

    // If Firestore gives nothing, try local cache as last resort
    if (results.isEmpty) {
      final localProducts = ref.read(productProvider);
      results = applyFilter([...localProducts], filter);
    }

    return applySortOrder(results, sortOrder);
  }

  // ── MODE 3: Text query (with optional filters) ────────────────────────────
  final localProducts = ref.read(productProvider);
  List<ProductModel> combinedResults = [];

  try {
    final remoteResults = await ref.watch(fastSearchProvider(query).future);

    final resultMap = <String, ProductModel>{};

    // Local matches first (in-memory, fast)
    if (localProducts.isNotEmpty) {
      final localMatches = SearchHelper.filterProducts(query, localProducts);
      for (final p in localMatches) {
        resultMap[p.productid ?? p.name ?? ''] = p;
      }
    }

    // Remote results fill in anything not in local cache
    for (final p in remoteResults) {
      resultMap[p.productid ?? p.name ?? ''] = p;
    }

    combinedResults = resultMap.values.toList();

    // Re-rank if sorting by relevance
    if (sortOrder == SortOrder.relevance && combinedResults.isNotEmpty) {
      combinedResults =
          SearchHelper.filterProducts(query, combinedResults).toList();
    }
  } catch (_) {
    // Fallback to local-only search
    combinedResults =
        SearchHelper.filterProducts(query, localProducts).toList();
  }

  // Apply filters on top of search results
  if (isFilterApplied) {
    combinedResults = applyFilter(combinedResults, filter);
  }

  // Apply sort
  combinedResults = applySortOrder(combinedResults, sortOrder);

  return combinedResults;
});

// ─────────────────────────────────────────────
// SEARCH SUGGESTIONS (live, while typing)
// ─────────────────────────────────────────────

final searchSuggestionsProvider = FutureProvider.autoDispose
    .family<List<ProductModel>, String>((ref, query) async {
  final trimmed = SearchHelper.normalize(query);
  if (trimmed.isEmpty) return [];

  // Use the SAME logic as the main search function (MODE 3)
  final localProducts = ref.read(productProvider);
  List<ProductModel> combinedResults = [];

  try {
    // This uses Algolia or Firestore arrayContains (like Vistaraa)
    final remoteResults = await ref.watch(fastSearchProvider(trimmed).future);

    final resultMap = <String, ProductModel>{};

    // 1) Local matches first (in-memory, fast)
    if (localProducts.isNotEmpty) {
      final localMatches = SearchHelper.filterProducts(trimmed, localProducts);
      for (final p in localMatches) {
        resultMap[p.productid ?? p.name ?? ''] = p;
      }
    }

    // 2) Remote results fill in anything not in local cache
    for (final p in remoteResults) {
      resultMap[p.productid ?? p.name ?? ''] = p;
    }

    combinedResults = resultMap.values.toList();

    // Re-rank and take first few for autocomplete
    combinedResults = SearchHelper.filterProducts(trimmed, combinedResults).take(10).toList();
    
    return combinedResults;
  } catch (e) {
    // Fallback to local-only search
    return SearchHelper.filterProducts(trimmed, localProducts).take(10).toList();
  }
});

// ─────────────────────────────────────────────
// PREFIX INDEX (for autocomplete chip suggestions)
// ─────────────────────────────────────────────

final prefixIndexProvider =
    Provider<Map<String, List<String>>>((ref) {
  final products = ref.watch(productProvider);
  final Map<String, Set<String>> idx = {};

  String normalize(String s) => s.toLowerCase().trim();

  for (final p in products) {
    final values = [
      p.name ?? '',
      p.category ?? '',
      p.brand ?? '',
    ];

    for (final value in values) {
      final tokens = value.split(RegExp(r'\s+'));
      for (final tk in tokens) {
        final t = normalize(tk);
        if (t.isEmpty) continue;

        final maxLen = t.length < 5 ? t.length : 5;
        for (int len = 1; len <= maxLen; len++) {
          final key = t.substring(0, len);
          idx.putIfAbsent(key, () => <String>{}).add(value);
        }
      }
    }
  }

  final out = <String, List<String>>{};
  idx.forEach((k, v) => out[k] = v.take(15).toList());

  return out;
});
