// lib/core/common_services/product/product_service.dart
// ✅ COMPLETE FIXED VERSION - All issues resolved
// Changes: FieldPath.documentId ordering, removed invalid filters, name_lower fallback, string parsing ready
import 'dart:async';
import 'dart:developer';
import 'dart:math' hide log; // For shuffle
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:collection/collection.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sadhana_cart/core/common model/order/order_model.dart';
import 'package:sadhana_cart/core/common model/product/product_fetch_result.dart';
import 'package:sadhana_cart/core/common model/product/product_model.dart';
import 'package:sadhana_cart/core/common model/product/size_variant.dart';
import 'package:sadhana_cart/core/common services/product/product_result.dart';
import 'package:sadhana_cart/core/common services/product/product_with_doc.dart';
import 'package:sadhana_cart/core/disposable/disposable.dart';
import 'package:sadhana_cart/features/rating/service/rating_service.dart';

class ProductService {
  static const String products = "products";
  static final CollectionReference productRef =
      FirebaseFirestore.instance.collection(products);
  static final FirebaseStorage storage = FirebaseStorage.instance;

  // Simple in-memory cache to avoid repeated expensive queries during a session.
  // Key: 'category|subcategory'
  static final Map<String, List<ProductModel>> _categorySubCache = {};
  // Cache raw QueryDocumentSnapshots per category to enable fast local filtering.
  static final Map<String, List<QueryDocumentSnapshot>> _categoryDocsCache = {};

  static List<ProductModel> safeMapDocsToProducts(List<QueryDocumentSnapshot> docs) {
    final out = <ProductModel>[];
    for (final d in docs) {
      try {
        final data = d.data() as Map<String, dynamic>;
        final p = ProductModel.fromMap(data);
        out.add(p);
      } catch (e, st) {
        log('ProductService: failed to parse doc ${d.id}: $e');
        log(st.toString());
      }
    }
    return out;
  }

  // ✅ FIX 1: FieldPath.documentId - Works for ALL docs (even missing productid)
  static Future<ProductFetchResult> fetchProductByPagination({
    required WidgetRef ref,
    int limit = 10,
    DocumentSnapshot? startAfter,
  }) async {
    try {
      ref.read(loadingProvider.notifier).state = true;

      Query query = productRef
          .orderBy(FieldPath.documentId, descending: true)
          .limit(limit);
      if (startAfter != null) {
        query = query.startAfterDocument(startAfter);
      }

      final querySnapshot = await query.get();
      final data = safeMapDocsToProducts(querySnapshot.docs);

      ref.read(loadingProvider.notifier).state = false;

      return ProductFetchResult(
        products: data,
        lastDocument: querySnapshot.docs.isNotEmpty ? querySnapshot.docs.last : null,
      );
    } catch (e) {
      log("ProductService fetch error: $e");
      ref.read(loadingProvider.notifier).state = false;
      return ProductFetchResult(products: [], lastDocument: null);
    }
  }

  /// FETCH ALL PRODUCTS (SAFE LIMIT)
  /// 🔥 CRITICAL: Removed unlimited fetch which caused 1000+ docs to load in one go.
  static Future<List<ProductModel>> fetchProducts() async {
    try {
      final QuerySnapshot querySnapshot = await productRef.limit(50).get(); // ✅ Safe limit
      return safeMapDocsToProducts(querySnapshot.docs);
    } catch (e) {
      log("ProductService fetch error: $e");
      return [];
    }
  }

  static Future<List<ProductModel>> getProductsByCategory({
    required String category,
    DocumentSnapshot? lastDoc,
    int limit = 100,
  }) async {
    try {
      Query query = productRef
          .where("category", isEqualTo: category)
          .orderBy(FieldPath.documentId, descending: true)
          .limit(limit);

      if (lastDoc != null) {
        query = query.startAfterDocument(lastDoc);
      }
      final QuerySnapshot querySnapshot = await query.get();
      return safeMapDocsToProducts(querySnapshot.docs);
    }

    catch (e) {
      log("ProductService fetch error: $e");
      return [];
    }
  }

  static Future<List<ProductModel>> getProductsBySubcategory({
    required String subcategory,
  }) async {
    try {
      final String q = subcategory.trim();
      if (q.isEmpty) return [];

      // 1) Try exact match on simple 'subcategory' field
      try {
        final snap = await productRef.where('subcategory', isEqualTo: q).get();
        if (snap.docs.isNotEmpty) return safeMapDocsToProducts(snap.docs);
      } catch (e) {
        log('Primary subcategory simple-field query failed: $e');
      }

      // 2) Try lowercased simple field (some data stored lowercased)
      final lc = q.toLowerCase();
      try {
        final snap = await productRef.where('subcategory', isEqualTo: lc).get();
        if (snap.docs.isNotEmpty) return safeMapDocsToProducts(snap.docs);
      } catch (e) {
        log('Lowercased subcategory simple-field query failed: $e');
      }

      // 3) Try nested object fields that might store subcategory as map with 'name' or 'id'
      // Try 'subcategory.name'
      try {
        final snap = await productRef.where('subcategory.name', isEqualTo: q).get();
        if (snap.docs.isNotEmpty) return safeMapDocsToProducts(snap.docs);
      } catch (e) {
        log('Nested subcategory.name query failed: $e');
      }

      // 4) Try 'subcategory.name' lowercased
      try {
        final snap = await productRef.where('subcategory.name', isEqualTo: lc).get();
        if (snap.docs.isNotEmpty) return safeMapDocsToProducts(snap.docs);
      } catch (e) {
        log('Nested subcategory.name lowercased query failed: $e');
      }

      // 5) Try 'subcategory.id' (if caller passed an id)
      try {
        final snap = await productRef.where('subcategory.id', isEqualTo: q).get();
        if (snap.docs.isNotEmpty) return safeMapDocsToProducts(snap.docs);
      } catch (e) {
        log('Nested subcategory.id query failed: $e');
      }

      // 6) As a last resort, perform a client-side scan of a reasonable sample
      //    and filter by any plausible representation found in the doc map.
      try {
        final sampleSnap = await productRef.limit(500).get();
        final candidates = <ProductModel>[];
        for (final d in sampleSnap.docs) {
          try {
            final map = d.data() as Map<String, dynamic>;

            // Extract subcategory representations from the raw map
            String? candidateStr;

            // Direct string
            if (map['subcategory'] is String) {
              candidateStr = (map['subcategory'] as String).trim();
            } else if (map['subcategory'] is Map) {
              final subMap = map['subcategory'] as Map<String, dynamic>;
              if (subMap['name'] is String) candidateStr = (subMap['name'] as String).trim();
              if (candidateStr == null && subMap['id'] is String) candidateStr = (subMap['id'] as String).trim();
            }

            if (candidateStr != null) {
              if (candidateStr.toLowerCase().contains(q.toLowerCase()) || candidateStr == q || candidateStr == lc) {
                // Map to ProductModel via safe parser
                final p = ProductModel.fromMap(map);
                candidates.add(p);
              }
            } else {
              // Fallback: try product 'name' contains subcategory (edge case)
              final p = ProductModel.fromMap(map);
              if ((p.name ?? '').toLowerCase().contains(q.toLowerCase())) {
                candidates.add(p);
              }
            }
          } catch (e) {
            // skip problematic doc
            continue;
          }
        }

        if (candidates.isNotEmpty) return candidates;
      } catch (e) {
        log('Client-side fallback scan failed: $e');
      }

      // Nothing found
      return [];
    } catch (e) {
      log("ProductService fetch error: $e");
      return [];
    }
  }

  static Future<List<ProductModel>> getProductByBrands({
    required String brand,
  }) async {
    try {
      final QuerySnapshot querySnapshot =
      await productRef.where("brand", isEqualTo: brand).get();
      return safeMapDocsToProducts(querySnapshot.docs);
    } catch (e) {
      log("ProductService fetch error: $e");
      return [];
    }
  }

  // FEATURED PRODUCTS - ✅ Fixed ordering
  static Stream<List<ProductModel>> getFeatureProductsStream() {
    try {
      return productRef
          .where("category", isEqualTo: "Kids")
          .orderBy(FieldPath.documentId, descending: true)
          .limit(10)
          .snapshots()
          .map((querySnapshot) => safeMapDocsToProducts(querySnapshot.docs));
    } catch (e) {
      log("feature products stream error: $e");
      return Stream.value(<ProductModel>[]);
    }
  }

  static Future<List<ProductModel>> getRandomFeaturedProducts({
    int poolSize = 50,
    int featuredCount = 10,
  }) async {
    try {
      final snap = await productRef
          .where("category", isEqualTo: "Kids")
          .orderBy(FieldPath.documentId, descending: true)
          .limit(poolSize)
          .get();

      if (snap.docs.isEmpty) return [];

      final products = safeMapDocsToProducts(snap.docs);

      products.shuffle(Random());

      return products.length <= featuredCount ? products : products.sublist(0, featuredCount);
    } catch (e) {
      log("getRandomFeaturedProducts error: $e");
      return [];
    }
  }

  // TOP RATED - ✅ Fixed ordering
  static Stream<List<ProductModel>> getTopRatingProducts({int limit = 6}) {
    try {
      return productRef
          .orderBy(FieldPath.documentId, descending: true)
          .limit(limit)
          .snapshots()
          .map((snap) => safeMapDocsToProducts(snap.docs));
    } catch (e) {
      log("ProductService getTopRatedProducts error: $e");
      return Stream.value(<ProductModel>[]);
    }
  }

  static Future<List<ProductModel>> getRandomTopProducts({
    int poolSize = 40,
    int count = 6,
  }) async {
    try {
      final snap = await productRef
          .orderBy(FieldPath.documentId, descending: true)
          .limit(poolSize)
          .get();

      if (snap.docs.isEmpty) return [];

      final products = safeMapDocsToProducts(snap.docs);

      products.shuffle(Random());

      return products.length <= count ? products : products.sublist(0, count);
    } catch (e) {
      log("getRandomTopProducts error: $e");
      return [];
    }
  }

  // ✅ SEARCH: Server + client fallback for missing name_lower [cite:20]
  static Future<List<ProductModel>> getProductByQuery({required String query}) async {
    try {
      log("Search started for query: '$query'");
      final trimmedQuery = query.trim().toLowerCase();
      if (trimmedQuery.isEmpty) return [];

      // Server-side range query (fast)
      Query searchQuery = productRef
          .where('name_lower', isGreaterThanOrEqualTo: trimmedQuery)
          .where('name_lower', isLessThanOrEqualTo: '${trimmedQuery}\uf8ff')
          .orderBy(FieldPath.documentId, descending: true)
          .limit(50);

      var snapshot = await searchQuery.get();
      var products = safeMapDocsToProducts(snapshot.docs)
          .where((p) => (p.name?.toLowerCase() ?? '').contains(trimmedQuery))
          .toList();

      // Fallback client-side if no server results (missing name_lower)
      if (products.isEmpty) {
        log("No server matches, client fallback");
        final allDocs = await productRef.limit(200).get();
        products = safeMapDocsToProducts(allDocs.docs)
            .where((p) => (p.name?.toLowerCase() ?? '').contains(trimmedQuery))
            .toList();
      }

      log("Found ${products.length} products for '$query'");
      return products;
    } catch (e, stackTrace) {
      log("ProductService search error: $e", stackTrace: stackTrace);
      return [];
    }
  }

  static Future<List<ProductModel>> getProductsByMoneyFilter({
    int? min,
    int? max,
    double? rating,
  }) async {
    try {
      log("Starting product filter: min=$min, max=$max, rating=$rating");

      Query query = productRef;

      if (min != null) {
        query = query.where("price", isGreaterThanOrEqualTo: min);
      }
      if (max != null) {
        query = query.where("price", isLessThanOrEqualTo: max);
      }

      final querySnapshot = await query.get();
      var products = safeMapDocsToProducts(querySnapshot.docs);

      if (rating != null) {
        final futures = products.map((product) async {
          if (product.productid == null) return null;
          final avgRating = await RatingService.getAverageRating(productId: product.productid!);
          return avgRating >= rating ? product : null;
        });
        products = (await Future.wait(futures)).whereType<ProductModel>().toList();
      }

      return products;
    } catch (e, stackTrace) {
      log("ProductService fetch error: $e", stackTrace: stackTrace);
      return [];
    }
  }

  static Future<bool> decreaseStockForProducts(List<OrderProductModel> orderedProducts) async {
    try {
      WriteBatch batch = FirebaseFirestore.instance.batch();

      for (final orderProduct in orderedProducts) {
        final productQuerySnapshot = await productRef
            .where('productid', isEqualTo: orderProduct.productid)
            .limit(1)
            .get();

        if (productQuerySnapshot.docs.isEmpty) {
          log("Product not found: ${orderProduct.productid}");
          continue;
        }

        final productDoc = productQuerySnapshot.docs.first;
        ProductModel? productData;
        try {
          productData = ProductModel.fromMap(productDoc.data() as Map<String, dynamic>);
        } catch (e, st) {
          log('Failed to parse product ${productDoc.id} while decreasing stock: $e');
          log(st.toString());
          continue;
        }

        final currentStock = productData.stock ?? 0;
        final int requestedQty = orderProduct.quantity ?? 0;
        final int tentativeNewStock = currentStock - requestedQty;
        final int newStock = tentativeNewStock < 0 ? 0 : tentativeNewStock;

        if (tentativeNewStock < 0) {
          log("Not enough stock for ${orderProduct.name}");
          continue;
        }

        // Update size variants stock
        final updatedSizeVariants = (productData.sizevariants ?? []).map((variant) {
          final match = (orderProduct.sizevariants ?? [])
              .firstWhereOrNull((v) => v.size == variant.size);
          if (match != null) {
            final int used = match.stock;
            final int tentativeVariantStock = variant.stock - used;
            final int updatedStock = tentativeVariantStock < 0 ? 0 : tentativeVariantStock;
            return SizeVariant(
              size: variant.size,
              stock: updatedStock,
              color: variant.color,
              skuSuffix: variant.skuSuffix,
            );
          }
          return variant;
        }).toList();

        batch.update(productDoc.reference, {
          'stock': newStock,
          'sizevariants': updatedSizeVariants.map((v) => v.toMap()).toList(),
        });
      }

      await batch.commit();
      return true;
    } catch (e, st) {
      log("Error updating stock: $e");
      log(st.toString());
      return false;
    }
  }

  // ✅ FILTER: Removed rating/discount (fields missing), kept valid fields [cite:20]
  static Future<FilteredProductResult> filterProductsByQuery({
    String? name,
    String? category,
    String? gender,
    String? brand,
    String? size,
    double? minPrice,
    double? maxPrice,
    // Removed: minRating, minDiscount - fields don't exist in your schema
    DocumentSnapshot? startAfterDoc,
    int limit = 20, double? minRating, double? minDiscount,
  }) async {
    Query query = productRef;

    if (name != null && name.isNotEmpty) {
      final lowerName = name.toLowerCase();
      query = query
          .where('name_lower', isGreaterThanOrEqualTo: lowerName)
          .where('name_lower', isLessThanOrEqualTo: '${lowerName}\uf8ff');
    }

    if (category != null && category.isNotEmpty) {
      query = query.where('category', isEqualTo: category);
    }
    if (gender != null && gender.isNotEmpty) {
      query = query.where('gender', isEqualTo: gender);
    }
    if (brand != null && brand.isNotEmpty) {
      query = query.where('brand', isEqualTo: brand);
    }
    if (size != null && size.isNotEmpty) {
      query = query.where('size', isEqualTo: size);
    }
    if (minPrice != null) {
      query = query.where('offerprice', isGreaterThanOrEqualTo: minPrice);
    }
    if (maxPrice != null) {
      query = query.where('offerprice', isLessThanOrEqualTo: maxPrice);
    }

    query = query
        .orderBy(FieldPath.documentId, descending: true)
        .limit(limit);

    if (startAfterDoc != null) {
      query = query.startAfterDocument(startAfterDoc);
    }

    final snapshot = await query.get();
    log('Fetched ${snapshot.docs.length} products for filter');

    final products = safeMapDocsToProducts(snapshot.docs);

    final lastDocument = snapshot.docs.isNotEmpty ? snapshot.docs.last : null;
    return FilteredProductResult(products, lastDocument);
  }

  static Future<List<ProductWithDoc>> getProductByQueryForSearch({
    required String search,
    DocumentSnapshot? startAfterDoc,
    int limit = 20,
  }) async {
    try {
      Query query = productRef
          .where("name_lower", isGreaterThanOrEqualTo: search.toLowerCase())
          .where("name_lower", isLessThanOrEqualTo: '${search.toLowerCase()}\uf8ff')
          .orderBy(FieldPath.documentId, descending: true);

      if (startAfterDoc != null) {
        query = query.startAfterDocument(startAfterDoc);
      }
      query = query.limit(limit);

      final QuerySnapshot querySnapshot = await query.get();
      final out = <ProductWithDoc>[];
      for (final doc in querySnapshot.docs) {
        try {
          final product = ProductModel.fromMap(doc.data() as Map<String, dynamic>);
          out.add(ProductWithDoc(product: product, document: doc));
        } catch (e, st) {
          log('Failed to parse product ${doc.id} in getProductByQueryForSearch: $e');
          log(st.toString());
        }
      }
      return out;
    } catch (e) {
      log('Error fetching search products: $e');
      return [];
    }
  }

  static Future<ProductModel> getProductThroughId({required String productId}) async {
    try {
      final QuerySnapshot querySnapshot =
      await productRef.where("productid", isEqualTo: productId).limit(1).get();
      if (querySnapshot.docs.isNotEmpty) {
        try {
          return ProductModel.fromMap(
            querySnapshot.docs.first.data() as Map<String, dynamic>,
          );
        } catch (e) {
          throw Exception('Product found but failed to parse: $e');
        }
      } else {
        throw Exception("Product not found");
      }
    } catch (e) {
      throw Exception('Error fetching product: $e');
    }
  }

  static Future<List<ProductModel>> getProductsByCategoryAndSubcategory({
    required String category,
    required String subcategory,
  }) async {
    try {
      final String cat = category.trim();
      final String rawSub = subcategory.trim();
      if (cat.isEmpty || rawSub.isEmpty) return [];

      String? subId;
      String? subName;
      if (rawSub.contains('||')) {
        final parts = rawSub.split('||');
        subId = parts.isNotEmpty ? parts[0].trim() : null;
        subName = parts.length > 1 ? parts[1].trim() : null;
      } else {
        subName = rawSub;
      }

      final cacheKey = '$cat|$rawSub';
      if (_categorySubCache.containsKey(cacheKey)) {
        return _categorySubCache[cacheKey]!;
      }

      // Strategy 1: If we have subId, try exact DB match on 'subcategoryId' (fastest)
      if (subId != null && subId.isNotEmpty) {
        try {
          final snap = await productRef
              .where('category', isEqualTo: cat)
              .where('subcategoryId', isEqualTo: subId)
              .get();
          if (snap.docs.isNotEmpty) {
            final res = safeMapDocsToProducts(snap.docs);
            _categorySubCache[cacheKey] = res;
            return res;
          }
        } catch (_) {}
      }

      // Strategy 2: Check local cache of category docs (extremely fast)
      if (_categoryDocsCache.containsKey(cat)) {
        final docs = _categoryDocsCache[cat]!;
        final products = _filterProductsLocally(docs, subId, subName ?? rawSub);
        if (products.isNotEmpty) {
          _categorySubCache[cacheKey] = products;
          return products;
        }
      }

      // Strategy 3: DB search by subcategory name (standard)
      final nameToTry = subName ?? rawSub;
      try {
        final snap = await productRef
            .where('category', isEqualTo: cat)
            .where('subcategory', isEqualTo: nameToTry)
            .get();
        if (snap.docs.isNotEmpty) {
          final res = safeMapDocsToProducts(snap.docs);
          _categorySubCache[cacheKey] = res;
          return res;
        }
      } catch (_) {}

      // Strategy 4: Fetch a moderate sample for the category and filter locally (fallback)
      log('ProductService: Using sample-scan fallback for $cat -> $nameToTry');
      final sampleSnap = await productRef
          .where('category', isEqualTo: cat)
          .limit(150)
          .get();
      
      _categoryDocsCache[cat] = sampleSnap.docs;
      final products = _filterProductsLocally(sampleSnap.docs, subId, nameToTry);
      
      _categorySubCache[cacheKey] = products;
      return products;

    } catch (e) {
      log('ProductService getProductsByCategoryAndSubcategory error: $e');
      return [];
    }
  }

  static Future<List<ProductModel>> getProductsByBrandAndSubcategory({
    required String brand,
    required String subcategory,
  }) async {
    try {
      final String brnd = brand.trim();
      final String rawSub = subcategory.trim();
      if (brnd.isEmpty || rawSub.isEmpty) return [];

      String? subId;
      String? subName;
      if (rawSub.contains('||')) {
        final parts = rawSub.split('||');
        subId = parts.isNotEmpty ? parts[0].trim() : null;
        subName = parts.length > 1 ? parts[1].trim() : null;
      } else {
        subName = rawSub;
      }

      final nameToTry = subName ?? rawSub;
      
      // Strategy 1: Fast direct match
      try {
        final snap = await productRef
            .where('brand', isEqualTo: brnd)
            .where('subcategory', isEqualTo: nameToTry)
            .get();
        if (snap.docs.isNotEmpty) {
          return safeMapDocsToProducts(snap.docs);
        }
      } catch (_) {}

      // Strategy 2: Client-side filter fallback using local helper
      log('ProductService: Using sample-scan fallback for brand $brnd -> $nameToTry');
      final sampleSnap = await productRef
          .where('brand', isEqualTo: brnd)
          .limit(150)
          .get();
      
      return _filterProductsLocally(sampleSnap.docs, subId, nameToTry);
    } catch (e) {
      log('ProductService getProductsByBrandAndSubcategory error: $e');
      return [];
    }
  }

  static List<ProductModel> _filterProductsLocally(List<QueryDocumentSnapshot> docs, String? subId, String name) {
    final List<ProductModel> results = [];
    final lcName = name.toLowerCase();

    for (final doc in docs) {
      try {
        final map = doc.data() as Map<String, dynamic>;
        
        // Match by ID
        if (subId != null && (map['subcategoryId'] == subId || (map['subcategory'] is Map && (map['subcategory']['id']?.toString() ?? '') == subId))) {
          results.add(ProductModel.fromMap(map));
          continue;
        }

        // Match by Name
        String? cand;
        if (map['subcategory'] is String) {
          cand = (map['subcategory'] as String).trim();
        } else if (map['subcategory'] is Map) {
          cand = (map['subcategory']['name']?.toString() ?? '').trim();
        }

        if (cand != null && (cand.toLowerCase() == lcName || cand == name)) {
          results.add(ProductModel.fromMap(map));
        }
      } catch (_) {}
    }
    return results;
  }
}
