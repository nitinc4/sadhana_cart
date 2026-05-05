import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_rating/flutter_rating.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:sadhana_cart/core/widgets/custom_elevated_button.dart';
import 'package:sadhana_cart/core/widgets/custom_outline_button.dart';
import 'package:sadhana_cart/core/widgets/loader.dart';
import 'package:sadhana_cart/core/widgets/snack_bar.dart';
import 'package:sadhana_cart/features/rating/view model/rating_notifier.dart';
import 'package:sadhana_cart/l10n/app_localizations.dart';

Future<void> showRatingDialog({
  required BuildContext context,
  required WidgetRef ref,
  required String productId,

  // 🔥 EDIT MODE (optional)
  double? existingRating,
  String? existingReview,
  List<String>? existingImages,
}) async {
  // ---------- INITIAL DATA ----------
  double userRating = existingRating ?? 0.0;

  final TextEditingController reviewController =
  TextEditingController(text: existingReview ?? '');

  final List<File> newImages = [];
  final List<String> oldImages = List.from(existingImages ?? []);

  bool isLoading = false;

  // ---------- PICK IMAGES ----------
  Future<void> pickImages(StateSetter setState) async {
    final picker = ImagePicker();
    final images = await picker.pickMultiImage(imageQuality: 80, limit: 5);

    if (images.isNotEmpty) {
      for (final img in images) {
        if (newImages.length < 5) {
          newImages.add(File(img.path));
        }
      }
      setState(() {});
    }
  }

  void removeNewImage(int index, StateSetter setState) {
    newImages.removeAt(index);
    setState(() {});
  }

  await showDialog(
    context: context,
    barrierDismissible: false,
    builder: (_) {
      final theme = Theme.of(context);

      return Dialog(
        insetPadding: const EdgeInsets.all(24),
        backgroundColor: Colors.transparent,
        child: Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: theme.colorScheme.surface,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Consumer(
            builder: (_, ref, __) {
              final ratingNotifier = ref.read(ratingProvider.notifier);

              return StatefulBuilder(
                builder: (context, setState) {
                  Future<void> submit() async {
                    if (isLoading) return;

                    if (userRating <= 0 ||
                        reviewController.text.trim().isEmpty) {
                      showCustomSnackbar(
                        context: context,
                        message: 'Please fill all fields',
                        type: ToastType.error,
                      );
                      return;
                    }

                    setState(() => isLoading = true);

                    final success = await ratingNotifier.addrating(
                      productId: productId,
                      rating: userRating,
                      comment: reviewController.text.trim(),
                      reviewImages:
                      newImages.isNotEmpty ? newImages : null,
                    );

                    setState(() => isLoading = false);

                    if (success) {
                      ref.invalidate(specificProductrating(productId));
                    }

                    if (context.mounted) {
                      Navigator.pop(context);
                      showCustomSnackbar(
                        context: context,
                        message: success
                            ? 'Thanks for your feedback!'
                            : 'Failed to submit rating',
                        type: success
                            ? ToastType.success
                            : ToastType.error,
                      );
                    }
                  }

                  return SingleChildScrollView(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          AppLocalizations.of(context)?.rateThisProduct ??
                              'Rate this Product',
                          style: theme.textTheme.titleMedium
                              ?.copyWith(fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(height: 16),

                        /// ⭐ RATING
                        StarRating(
                          rating: userRating,
                          size: 36,
                          starCount: 5,
                          allowHalfRating: true,
                          color: theme.colorScheme.secondary,
                          onRatingChanged: (r) =>
                              setState(() => userRating = r),
                        ),

                        const SizedBox(height: 20),

                        /// 📝 REVIEW
                        TextField(
                          controller: reviewController,
                          maxLines: 3,
                          decoration: InputDecoration(
                            hintText:
                            AppLocalizations.of(context)
                                ?.writeYourReview ??
                                'Write your review here',
                            filled: true,
                            fillColor:
                            theme.colorScheme.background,
                            border: OutlineInputBorder(
                              borderRadius:
                              BorderRadius.circular(8),
                            ),
                          ),
                        ),

                        const SizedBox(height: 16),

                        /// 🖼️ OLD IMAGES
                        if (oldImages.isNotEmpty) ...[
                          SizedBox(
                            height: 80,
                            child: ListView.builder(
                              scrollDirection: Axis.horizontal,
                              itemCount: oldImages.length,
                              itemBuilder: (_, i) => Container(
                                margin:
                                const EdgeInsets.only(right: 8),
                                width: 70,
                                height: 70,
                                decoration: BoxDecoration(
                                  borderRadius:
                                  BorderRadius.circular(8),
                                  image: DecorationImage(
                                    image:
                                    NetworkImage(oldImages[i]),
                                    fit: BoxFit.cover,
                                  ),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 12),
                        ],

                        /// 🆕 NEW IMAGES
                        if (newImages.isNotEmpty) ...[
                          SizedBox(
                            height: 80,
                            child: ListView.builder(
                              scrollDirection: Axis.horizontal,
                              itemCount: newImages.length,
                              itemBuilder: (_, i) => Stack(
                                children: [
                                  Container(
                                    margin: const EdgeInsets.only(
                                        right: 8),
                                    width: 70,
                                    height: 70,
                                    decoration: BoxDecoration(
                                      borderRadius:
                                      BorderRadius.circular(8),
                                      image: DecorationImage(
                                        image: FileImage(
                                            newImages[i]),
                                        fit: BoxFit.cover,
                                      ),
                                    ),
                                  ),
                                  Positioned(
                                    top: 2,
                                    right: 2,
                                    child: GestureDetector(
                                      onTap: () =>
                                          removeNewImage(i, setState),
                                      child: const CircleAvatar(
                                        radius: 10,
                                        backgroundColor:
                                        Colors.black54,
                                        child: Icon(Icons.close,
                                            size: 12,
                                            color: Colors.white),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(height: 12),
                        ],

                        /// ➕ ADD IMAGE
                        if (newImages.length < 5)
                          OutlinedButton.icon(
                            onPressed: isLoading
                                ? null
                                : () => pickImages(setState),
                            icon: const Icon(Icons.add_photo_alternate),
                            label: const Text('Add Photos'),
                          ),

                        const SizedBox(height: 20),

                        /// ACTIONS
                        Row(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            CustomOutlineButton(
                              onPressed: () => Navigator.pop(context),
                              child: const Text('Cancel'),
                            ),
                            const SizedBox(width: 10),
                            SizedBox(
                              height: 40,
                              width: 100,
                              child: CustomElevatedButton(
                                onPressed: submit,
                                child: isLoading
                                    ? const SizedBox(
                                        height: 18,
                                        width: 18,
                                        child: Loader(size: 16),
                                      )
                                    : const Text('Submit'),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  );
                },
              );
            },
          ),
        ),
      );
    },
  );
}
