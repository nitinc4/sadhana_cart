import 'dart:io';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sadhana_cart/features/rating/model/rating_model.dart';
import 'package:sadhana_cart/features/rating/model/rating_state.dart';
import 'package:sadhana_cart/features/rating/service/rating_service.dart';

/// ---------------- PROVIDERS ----------------

final ratingProvider =
StateNotifierProvider<RatingNotifier, RatingState>(
      (ref) => RatingNotifier(),
);

final specificProductrating =
FutureProvider.autoDispose.family<List<RatingModel>, String>(
      (ref, productId) async {
    return await RatingService.fetchRating(productId: productId);
  },
);

final avgRatingProvider =
FutureProvider.autoDispose.family<double, String>(
      (ref, productId) async {
    return await RatingService.getAverageRating(productId: productId);
  },
);

/// ---------------- NOTIFIER ----------------

class RatingNotifier extends StateNotifier<RatingState> {
  RatingNotifier() : super(RatingState.initialState());

  /// ---------- ADD RATING ----------
  Future<bool> addrating({
    required String productId,
    required double rating,
    required String comment,
    List<File>? reviewImages,
  }) async {
    state = state.copyWith(isLoading: true);

    final isSuccess = await RatingService.addRating(
      productId: productId,
      rating: rating,
      comment: comment,
      reviewImages: reviewImages,
    );

    state = state.copyWith(isLoading: false);

    if (isSuccess) {
      state = state.copyWith(
        ratings: await fetchProductRating(productId: productId),
      );
    }

    return isSuccess;
  }

  /// ---------- UPDATE RATING ----------
  Future<bool> updaterating({
    required String ratingId,
    required String productId,
    required double rating,
    required String comment,
    List<File>? newReviewImages,
    required List<String> remainingOldImages,
  }) async {
    state = state.copyWith(isLoading: true);

    final isSuccess = await RatingService.updateOwnRating(
      ratingId: ratingId,
      productId: productId,
      rating: rating,
      comment: comment,
      newReviewImages: newReviewImages,
      remainingOldImages: remainingOldImages,
    );

    state = state.copyWith(isLoading: false);

    if (isSuccess) {
      state = state.copyWith(
        ratings: await fetchProductRating(productId: productId),
      );
    }

    return isSuccess;
  }

  /// ---------- DELETE RATING ----------
  Future<bool> deleteRating({
    required String ratingId,
    required String productId,
  }) async {
    state = state.copyWith(isLoading: true);

    final isSuccess = await RatingService.deleteUserOwnRating(
      productId: productId,
      ratingId: ratingId,
    );

    state = state.copyWith(isLoading: false);

    if (isSuccess) {
      state = state.copyWith(
        ratings: await fetchProductRating(productId: productId),
      );
    }

    return isSuccess;
  }

  /// ---------- FETCH PRODUCT RATINGS ----------
  Future<List<RatingModel>> fetchProductRating({
    required String productId,
  }) async {
    try {
      final data =
      await RatingService.fetchRating(productId: productId);

      state = state.copyWith(ratings: data);
      return data;
    } catch (e) {
      state = state.copyWith(
        ratings: [],
        error: e.toString(),
      );
      return [];
    }
  }
}
