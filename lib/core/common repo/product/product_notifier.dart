import 'dart:developer';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sadhana_cart/core/common model/product/product_model.dart';
import 'package:sadhana_cart/core/common services/product/product_service.dart';

final firestoreProvider = Provider<FirebaseFirestore>((ref) {
  return FirebaseFirestore.instance;
});

/// Main paginated list used on HomePageMobile
final productProvider =
StateNotifierProvider<ProductNotifier, List<ProductModel>>(
      (ref) => ProductNotifier(ref),
);

final productBySubcategoryProvider =
FutureProvider.autoDispose.family<List<ProductModel>, String>(
      (ref, subcategory) async {
    return ProductService.getProductsBySubcategory(subcategory: subcategory);
  },
);

// New: products filtered by both category and subcategory (strict match)
// Use a stable String key to avoid Map identity issues when rebuilding widgets.
// Key format: '<category>|<subcategoryId>||<subcategoryName>'
final productByCategoryAndSubcategoryProvider =
    FutureProvider.autoDispose.family<List<ProductModel>, String>(
  (ref, key) async {
    // Split by first '|' to separate category from the rest
    final firstPipeIndex = key.indexOf('|');
    final category = firstPipeIndex > 0 ? key.substring(0, firstPipeIndex) : '';
    final subcategory = firstPipeIndex > 0 ? key.substring(firstPipeIndex + 1) : '';
    return ProductService.getProductsByCategoryAndSubcategory(
      category: category,
      subcategory: subcategory,
    );
  },
);

final productsByBrandAndSubcategoryProvider =
    FutureProvider.autoDispose.family<List<ProductModel>, String>(
  (ref, key) async {
    // Split by first '|' to separate brand from the rest
    final firstPipeIndex = key.indexOf('|');
    final brand = firstPipeIndex > 0 ? key.substring(0, firstPipeIndex) : '';
    final subcategory = firstPipeIndex > 0 ? key.substring(firstPipeIndex + 1) : '';
    return ProductService.getProductsByBrandAndSubcategory(
      brand: brand,
      subcategory: subcategory,
    );
  },
);

// Featured products – random each refresh
final getFutureproductProvider =
FutureProvider.autoDispose<List<ProductModel>>((ref) async {
  return ProductService.getRandomFeaturedProducts();
});

// Recommended – random each refresh
final topRatedProductsProvider =
FutureProvider.autoDispose<List<ProductModel>>((ref) async {
  return ProductService.getRandomTopProducts();
});

// Search
final productByQueryProvider =
FutureProvider.autoDispose.family<List<ProductModel>, String>(
      (ref, query) async {
    return ProductService.getProductByQuery(query: query);
  },
);

final productByMinMaxAmountProvider =
FutureProvider.autoDispose.family<List<ProductModel>, Map<String, dynamic>>(
      (ref, map) async {
    return ProductService.getProductsByMoneyFilter(
      min: map["min"] ?? 0,
      max: map["max"] ?? 999999,
    );
  },
);

final productByIdProvider =
FutureProvider.autoDispose.family<ProductModel, String>(
      (ref, productId) async {
    return ProductService.getProductThroughId(productId: productId);
  },
);

// Products by Category
final productsByCategoryProvider = FutureProvider.autoDispose.family<List<ProductModel>, String>(
      (ref, category) async {
    final qv = category.trim();
    final querySnapshot = await FirebaseFirestore.instance
        .collection(ProductService.products)
        .where('category', isEqualTo: qv)
        .get();
    return ProductService.safeMapDocsToProducts(querySnapshot.docs);
  },
);

// Products by Brand
final productsByBrandProvider = FutureProvider.autoDispose.family<List<ProductModel>, String>(
      (ref, brand) async {
    // Try both lowercase 'brand' and capitalized 'Brand' queries in parallel to be safe
    final qv = brand.trim();
    final col = FirebaseFirestore.instance.collection(ProductService.products);
    
    final queries = await Future.wait([
      col.where('brand', isEqualTo: qv).get().catchError((_) => null),
      col.where('Brand', isEqualTo: qv).get().catchError((_) => null),
      col.where('brand ', isEqualTo: qv).get().catchError((_) => null),
    ]);
    
    final Map<String, QueryDocumentSnapshot> uniqueDocs = {};
    for (final snap in queries) {
      if (snap == null) continue;
      for (final doc in (snap as QuerySnapshot).docs) {
        uniqueDocs[doc.id] = doc;
      }
    }
    return ProductService.safeMapDocsToProducts(uniqueDocs.values.toList());
  },
);

// Products by Gender
final productsByGenderProvider = FutureProvider.autoDispose.family<List<ProductModel>, String>(
      (ref, gender) async {
    final qv = gender.trim();
    final col = FirebaseFirestore.instance.collection(ProductService.products);
    
    final queries = await Future.wait([
      col.where('gender', isEqualTo: qv).get().catchError((_) => null),
      col.where('Gender', isEqualTo: qv).get().catchError((_) => null),
      col.where('gender ', isEqualTo: qv).get().catchError((_) => null),
    ]);
    
    final Map<String, QueryDocumentSnapshot> uniqueDocs = {};
    for (final snap in queries) {
      if (snap == null) continue;
      for (final doc in (snap as QuerySnapshot).docs) {
        uniqueDocs[doc.id] = doc;
      }
    }
    return ProductService.safeMapDocsToProducts(uniqueDocs.values.toList());
  },
);

// NEW: Robust Featured Products provider
final featuredProductsProvider = FutureProvider.autoDispose<List<ProductModel>>((ref) async {
  try {
    final col = FirebaseFirestore.instance.collection(ProductService.products);
    final Map<String, QueryDocumentSnapshot> uniqueDocs = {};

    // Try multiple common patterns for marking featured products
    final queries = <Future<QuerySnapshot>>[];

    // 1) boolean field 'featured' == true
    queries.add(col.where('featured', isEqualTo: true).get());

    // 2) boolean field 'isFeatured' == true
    queries.add(col.where('isFeatured', isEqualTo: true).get());

    // 3) array field 'tags' contains 'featured'
    queries.add(col.where('tags', arrayContains: 'featured').get());

    // 4) string field 'featured' == 'true' (some datasets store as string)
    queries.add(col.where('featured', isEqualTo: 'true').get());

    // Execute queries in parallel with timeout handling
    // ignore: invalid_return_type_for_catch_error
    final results = await Future.wait(queries.map((q) => q.catchError((_) => null)));

    for (final snap in results) {
      for (final d in snap.docs) {
        uniqueDocs[d.id] = d;
      }
    }

    // If none found, fallback to ProductService random featured fetch
    if (uniqueDocs.isEmpty) {
      final fallback = await ProductService.getRandomFeaturedProducts();
      return fallback;
    }

    // Map documents to ProductModel
    final docs = uniqueDocs.values.toList();
    return ProductService.safeMapDocsToProducts(docs);
  } catch (e) {
    // In case of any error, return an empty list (caller shows empty state)
    log('featuredProductsProvider error: $e');
    return [];
  }
});

class ProductNotifier extends StateNotifier<List<ProductModel>> {
  final Ref ref;
  DocumentSnapshot? _lastDocument;
  bool _hasMore = true;
  bool _isLoading = false;

  /// Page size (no longer used, fetching all for client-side pagination)
  final int _limit = 1000;

  ProductNotifier(this.ref) : super([]);

  /// Called once when the screen opens
  Future<void> initializeProducts() async {
    state = [];
    _lastDocument = null;
    _hasMore = true;
    await fetchNextProducts();
    state = [...state]..shuffle(); // keep your shuffle behavior
  }

  /// Next page (infinite scroll)
  Future<void> fetchNextProducts() async {
    if (_isLoading || !_hasMore) return;

    _isLoading = true;
    try {
      Query query = FirebaseFirestore.instance
          .collection(ProductService.products)
          .orderBy(FieldPath.documentId, descending: true)
          .limit(1000); // Fetch up to 1000 to paginate on client side

      if (_lastDocument != null) {
        query = query.startAfterDocument(_lastDocument!);
      }

      final snapshot = await query.get();

      if (snapshot.docs.isNotEmpty) {
        final products = ProductService.safeMapDocsToProducts(snapshot.docs);
        state = [...state, ...products];

        _lastDocument = snapshot.docs.last;

        if (products.length < _limit) {
          _hasMore = false;
        }
      } else {
        _hasMore = false;
      }
    } catch (e) {
      log('Error fetching products: ${e.toString()}');
    } finally {
      _isLoading = false;
    }
  }

  void resetPagination() {
    _lastDocument = null;
    _hasMore = true;
  }

  /// Refresh from Firestore and shuffle
  Future<void> refreshProducts() async {
    resetPagination();
    state = [];
    _hasMore = true;
    await fetchNextProducts();
    state = [...state]..shuffle();
  }

  /// Shuffle already loaded products
  void shuffleExistingProducts() {
    if (state.isEmpty) return;
    state = [...state]..shuffle();
  }

  List<ProductModel> filterProducts({required String query}) {
    final q = query.toLowerCase();
    return state.where((product) {
      return (product.name?.toLowerCase().contains(q) ?? false) ||
          (product.category?.toLowerCase().contains(q) ?? false) ||
          (product.subcategory?.toLowerCase().contains(q) ?? false) ||
          (product.brand?.toLowerCase().contains(q) ?? false);
    }).toList();
  }

  bool get hasMore => _hasMore;
  bool get isLoading => _isLoading;
  int get totalProducts => state.length;
}
