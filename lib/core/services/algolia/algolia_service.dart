import 'dart:convert';
import 'dart:developer' show log;
import 'package:dio/dio.dart';
import 'package:sadhana_cart/core/common%20model/product/product_model.dart';
import 'package:sadhana_cart/core/config/algolia_config.dart';

class AlgoliaService {
  static final AlgoliaService _instance = AlgoliaService._internal();

  late Dio _dio;
  bool _initialized = false;

  factory AlgoliaService() {
    return _instance;
  }

  AlgoliaService._internal();

  /// Initialize Algolia from config
  void initializeFromConfig() {
    if (!AlgoliaConfig.isConfigured()) {
      log('[Algolia] Configuration incomplete - skipping initialization');
      return;
    }
    initialize(
      applicationId: AlgoliaConfig.applicationId,
      apiKey: AlgoliaConfig.apiKey,
      indexName: AlgoliaConfig.indexName,
    );
  }

  /// Initialize Algolia with your credentials
  void initialize({
    required String applicationId,
    required String apiKey,
    String indexName = 'products',
  }) {
    try {

      _dio = Dio(
        BaseOptions(
          baseUrl: 'https://$applicationId-dsn.algolia.net/api/v1/indexes/$indexName',
          headers: {
            'X-Algolia-API-Key': apiKey,
            'X-Algolia-Application-Id': applicationId,
            'Content-Type': 'application/json',
          },
          connectTimeout: const Duration(seconds: 10),
          receiveTimeout: const Duration(seconds: 10),
        ),
      );

      _initialized = true;
      log('[Algolia] Initialized successfully for index: $indexName');
    } catch (e) {
      log('[Algolia] Initialization failed: $e');
    }
  }

  /// Search products by query
  Future<List<ProductModel>> searchProducts(
    String query, {
    int hitsPerPage = 20,
    int page = 0,
  }) async {
    if (!_initialized) {
      log('[Algolia] Service not initialized');
      return [];
    }

    if (query.trim().isEmpty) {
      return [];
    }

    try {
      final response = await _dio.post(
        '/query',
        data: jsonEncode({
          'query': query,
          'hitsPerPage': hitsPerPage,
          'page': page,
        }),
      );

      final hits = response.data['hits'] as List?;
      if (hits == null) return [];

      log('[Algolia] Found ${hits.length} results for "$query"');

      return hits
          .map((hit) => ProductModel.fromMap(hit as Map<String, dynamic>))
          .toList();
    } catch (e) {
      log('[Algolia] Search error: $e');
      return [];
    }
  }

  /// Search with filters (e.g., by category, price range)
  Future<List<ProductModel>> searchProductsWithFilters(
    String query, {
    String? category,
    double? minPrice,
    double? maxPrice,
    String? brand,
    int hitsPerPage = 20,
  }) async {
    if (!_initialized) {
      log('[Algolia] Service not initialized');
      return [];
    }

    if (query.trim().isEmpty) {
      return [];
    }

    try {
      // Build filters
      List<String> filters = [];

      if (category != null && category.isNotEmpty) {
        filters.add('category:"$category"');
      }

      if (minPrice != null && maxPrice != null) {
        filters.add('price >= $minPrice AND price <= $maxPrice');
      } else if (minPrice != null) {
        filters.add('price >= $minPrice');
      } else if (maxPrice != null) {
        filters.add('price <= $maxPrice');
      }

      if (brand != null && brand.isNotEmpty) {
        filters.add('brand:"$brand"');
      }

      final response = await _dio.post(
        '/query',
        data: jsonEncode({
          'query': query,
          'hitsPerPage': hitsPerPage,
          if (filters.isNotEmpty) 'filters': filters.join(' AND '),
        }),
      );

      final hits = response.data['hits'] as List? ?? [];

      log('[Algolia] Found ${hits.length} filtered results');

      return hits
          .map((hit) => ProductModel.fromMap(hit as Map<String, dynamic>))
          .toList();
    } catch (e) {
      log('[Algolia] Filtered search error: $e');
      return [];
    }
  }

  /// Get Algolia autocomplete suggestions (Rich objects)
  Future<List<ProductModel>> getAutocompleteProductSuggestions(String query) async {
    if (!_initialized || query.trim().isEmpty) {
      return [];
    }

    try {
      final response = await _dio.post(
        '/query',
        data: jsonEncode({
          'query': query,
          'hitsPerPage': 10,
          // get essential fields for rich UI
          'attributesToRetrieve': ['productid', 'name', 'images', 'price', 'offerprice', 'category'],
        }),
      );

      final hits = response.data['hits'] as List? ?? [];

      return hits
          .map((hit) => ProductModel.fromMap(hit as Map<String, dynamic>))
          .toList();
    } catch (e) {
      log('[Algolia] Autocomplete error: $e');
      return [];
    }
  }


  /// Check if initialized
  bool get isInitialized => _initialized;
}

