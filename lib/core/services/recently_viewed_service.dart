import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'dart:developer';

class RecentlyViewedService {
  static final FirebaseAuth _auth = FirebaseAuth.instance;
  static final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  /// Collection path for user data
  static const String _usersCollection = 'users';
  static const String _recentlyViewedField = 'recentlyViewedProducts';

  /// Local cache for offline support
  static const String _localCacheKey = 'recentlyViewedCache';

  /// Get current user ID
  static String? _getCurrentUserId() {
    return _auth.currentUser?.uid;
  }

  /// Save recently viewed product IDs to user's Firestore document and local cache
  static Future<void> saveRecentlyViewed(List<String> productIds) async {
    try {
      final userId = _getCurrentUserId();
      if (userId == null) {
        log('RecentlyViewedService: No user logged in, cannot save recently viewed');
        // Still save to local cache for offline support
        await _saveLocalCache(productIds);
        return;
      }

      // Save to Firestore (primary)
      await _firestore
          .collection(_usersCollection)
          .doc(userId)
          .update({
        _recentlyViewedField: productIds,
      });

      // Also save to local cache for offline/faster access
      await _saveLocalCache(productIds);

      log('RecentlyViewedService: Saved ${productIds.length} recently viewed products for user $userId');
    } catch (e) {
      log('RecentlyViewedService: Error saving recently viewed: $e');
      // Fallback to local cache
      await _saveLocalCache(productIds);
    }
  }

  /// Load recently viewed product IDs from user's Firestore document with fallback to local cache
  static Future<List<String>> loadRecentlyViewed() async {
    try {
      final userId = _getCurrentUserId();
      if (userId == null) {
        log('RecentlyViewedService: No user logged in, loading from local cache');
        // Return local cache if no user
        return await _loadLocalCache();
      }

      final userDoc = await _firestore
          .collection(_usersCollection)
          .doc(userId)
          .get();

      if (!userDoc.exists) {
        log('RecentlyViewedService: User document does not exist, checking local cache');
        return await _loadLocalCache();
      }

      final data = userDoc.data();
      if (data == null || !data.containsKey(_recentlyViewedField)) {
        log('RecentlyViewedService: No recently viewed products found in Firestore');
        return await _loadLocalCache();
      }

      final recentlyViewed = data[_recentlyViewedField];
      if (recentlyViewed is List) {
        final productIds = recentlyViewed.cast<String>();
        log('RecentlyViewedService: Loaded ${productIds.length} recently viewed products for user $userId');
        // Update local cache with Firestore data
        await _saveLocalCache(productIds);
        return productIds;
      }

      return await _loadLocalCache();
    } catch (e) {
      log('RecentlyViewedService: Error loading recently viewed from Firestore: $e, using local cache');
      return await _loadLocalCache();
    }
  }

  /// Clear recently viewed products (on logout)
  static Future<void> clearRecentlyViewed() async {
    try {
      final userId = _getCurrentUserId();
      if (userId != null) {
        // Clear from Firestore
        await _firestore
            .collection(_usersCollection)
            .doc(userId)
            .update({
          _recentlyViewedField: FieldValue.delete(),
        });
        log('RecentlyViewedService: Cleared recently viewed products for user $userId from Firestore');
      }

      // Also clear local cache on logout
      await _clearLocalCache();
      log('RecentlyViewedService: Cleared local cache');
    } catch (e) {
      log('RecentlyViewedService: Error clearing recently viewed: $e');
      // Still try to clear local cache
      await _clearLocalCache();
    }
  }

  /// Save to local Hive cache for offline support
  static Future<void> _saveLocalCache(List<String> productIds) async {
    try {
      final box = Hive.box<String>('recentlyViewed');
      // Store as a comma-separated string for simplicity
      await box.put(_localCacheKey, productIds.join(','));
      log('RecentlyViewedService: Saved ${productIds.length} products to local cache');
    } catch (e) {
      log('RecentlyViewedService: Error saving to local cache: $e');
    }
  }

  /// Load from local Hive cache
  static Future<List<String>> _loadLocalCache() async {
    try {
      final box = Hive.box<String>('recentlyViewed');
      final cached = box.get(_localCacheKey);
      if (cached != null && cached.isNotEmpty) {
        final productIds = cached.split(',');
        log('RecentlyViewedService: Loaded ${productIds.length} products from local cache');
        return productIds;
      }
    } catch (e) {
      log('RecentlyViewedService: Error loading from local cache: $e');
    }
    return [];
  }

  /// Clear local Hive cache
  static Future<void> _clearLocalCache() async {
    try {
      final box = Hive.box<String>('recentlyViewed');
      await box.delete(_localCacheKey);
      log('RecentlyViewedService: Local cache cleared');
    } catch (e) {
      log('RecentlyViewedService: Error clearing local cache: $e');
    }
  }
}
