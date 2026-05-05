import 'dart:developer' show log;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sadhana_cart/core/common model/product/product_model.dart';
import 'package:sadhana_cart/core/common repo/product/product_notifier.dart';
import 'package:sadhana_cart/core/common repo/cart/cart_notifier.dart';
import 'package:sadhana_cart/core/services/recently_viewed_service.dart';

/// Lightweight recommendation helper
/// - uses: recent search queries, recently viewed product ids, items in cart
/// - scores local `productProvider` products and returns a ranked list

final userSearchHistoryProvider = StateProvider<List<String>>((ref) => []);

final userRecentlyViewedProvider = FutureProvider<List<String>>((ref) async {
  return await RecentlyViewedService.loadRecentlyViewed();
});

/// Mutable provider for updating recently viewed products
final userRecentlyViewedNotifierProvider = StateNotifierProvider<
    UserRecentlyViewedNotifier,
    List<String>>((ref) => UserRecentlyViewedNotifier());

class UserRecentlyViewedNotifier extends StateNotifier<List<String>> {
  UserRecentlyViewedNotifier() : super([]) {
    _loadInitial();
  }

  Future<void> _loadInitial() async {
    final saved = await RecentlyViewedService.loadRecentlyViewed();
    state = saved;
    log('UserRecentlyViewedNotifier: Loaded ${saved.length} recently viewed products on init');
  }

  Future<void> addProduct(String productId) async {
    final updated = [productId, ...state.where((e) => e != productId)]
        .take(30)
        .toList();
    state = updated;
    await RecentlyViewedService.saveRecentlyViewed(updated);
    log('UserRecentlyViewedNotifier: Added product $productId, total: ${updated.length}');
  }

  Future<void> clear() async {
    state = [];
    await RecentlyViewedService.clearRecentlyViewed();
    log('UserRecentlyViewedNotifier: Cleared all recently viewed products');
  }

  /// Reload recently viewed products (called when user logs in/out to get user-specific data)
  Future<void> reload() async {
    final saved = await RecentlyViewedService.loadRecentlyViewed();
    state = saved;
    log('UserRecentlyViewedNotifier: Reloaded ${saved.length} recently viewed products after auth change');
  }
}

final userRecommendationsProvider = Provider<List<ProductModel>>((ref) {
  final localProducts = ref.watch(productProvider);
  final searches = ref.watch(userSearchHistoryProvider);
  final viewedAsync = ref.watch(userRecentlyViewedProvider);
  final cartState = ref.watch(cartProvider);

  if (localProducts.isEmpty) return [];

  // scoring weights
  const searchWeight = 2.0; // match to search queries
  const viewedWeight = 3.0; // viewed items are strong signal
  const cartWeight = 4.0; // items in cart are strongest

  final Map<String, double> scores = {};

  String normalize(String s) => s.toLowerCase();

  // Extract viewed list from AsyncValue
  final viewed = viewedAsync.maybeWhen(
    data: (d) => d,
    orElse: () => <String>[],
  );

  for (final p in localProducts) {
    var score = 0.0;
    final pname = normalize(p.name ?? '');
    final cat = normalize(p.category ?? '');
    final brand = normalize(p.brand ?? '');
    final pid = p.productid ?? '';

    // Cart items: if same productId present, boost heavily
    if (cartState.cart.any((c) => (c.product.productid ?? '') == pid)) {
      score += cartWeight * 2;
    }

    // Viewed: if productId in viewed list
    if (viewed.contains(pid)) {
      score += viewedWeight;
    }

    // Search keywords: check search history tokens
    for (final q in searches) {
      final qn = normalize(q);
      if (qn.isEmpty) continue;
      if (pname.contains(qn)) score += searchWeight * 1.8;
      else if (cat.contains(qn)) score += searchWeight * 1.4;
      else if (brand.contains(qn)) score += searchWeight * 1.2;
    }

    // fallback small boost for recentness (prefer smaller product indices)
    // not available here; keep neutral

    if (score > 0) scores[pid] = score;
  }

  // If scored list is empty, fallback to top-rated provider for some items
  if (scores.isEmpty) {
    final top = ref.read(topRatedProductsProvider).maybeWhen(data: (d) => d, orElse: () => <ProductModel>[]);
    return top.take(8).toList();
  }

  // build sorted products list
  final items = scores.entries.toList()
    ..sort((a, b) => b.value.compareTo(a.value));

  final recommended = <ProductModel>[];
  for (final e in items) {
    try {
      final product = localProducts.firstWhere((p) => (p.productid ?? '') == e.key);
      recommended.add(product);
    } catch (_) {
      // ignore missing
    }
    if (recommended.length >= 12) break;
  }

  // If not enough, append some top-rated
  if (recommended.length < 8) {
    final top = ref.read(topRatedProductsProvider).maybeWhen(data: (d) => d, orElse: () => <ProductModel>[]);
    for (final p in top) {
      if (recommended.length >= 8) break;
      if (!recommended.any((r) => (r.productid ?? '') == (p.productid ?? ''))) recommended.add(p);
    }
  }

  log('Recommendations built: ${recommended.length} items');
  return recommended;
});

