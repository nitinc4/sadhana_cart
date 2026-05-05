import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_rating/flutter_rating.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:sadhana_cart/core/widgets/loader.dart';
import 'package:sadhana_cart/core/widgets/snack_bar.dart';
import 'package:sadhana_cart/features/rating/view model/rating_notifier.dart';

Future<void> showEditRatingDialog({
  required BuildContext context,
  required WidgetRef ref,
  required String productId,
  required String ratingId,
  required double existingRating,
  required String existingReview,
  required List<String> existingImages,
}) async {
  final theme = Theme.of(context);
  final isDark = theme.brightness == Brightness.dark;

  double userRating = existingRating;
  final reviewController =
  TextEditingController(text: existingReview);

  final List<String> oldImages =
  List.from(existingImages);
  final List<File> newImages = [];

  bool isLoading = false;

  Future<void> pickImages(StateSetter setState) async {
    final picker = ImagePicker();
    final picked =
    await picker.pickMultiImage(imageQuality: 80);

    if (picked.isNotEmpty) {
      for (final image in picked) {
        newImages.add(File(image.path));
      }
      setState(() {});
    }
  }

  await showDialog(
    context: context,
    barrierDismissible: false,
    builder: (_) {
      return StatefulBuilder(
        builder: (context, setState) {
          Future<void> submit() async {
            if (userRating <= 0 ||
                reviewController.text.trim().isEmpty) {
              showCustomSnackbar(
                context: context,
                message: "Please fill all fields",
                type: ToastType.error,
              );
              return;
            }

            setState(() => isLoading = true);

            final success = await ref
                .read(ratingProvider.notifier)
                .updaterating(
              ratingId: ratingId,
              productId: productId,
              rating: userRating,
              comment: reviewController.text.trim(),
              newReviewImages:
              newImages.isNotEmpty ? newImages : null,
              remainingOldImages: oldImages,
            );

            setState(() => isLoading = false);

            if (success && context.mounted) {
              ref.invalidate(
                  specificProductrating(productId));
              Navigator.pop(context);
              showCustomSnackbar(
                context: context,
                message: "Rating updated successfully",
                type: ToastType.success,
              );
            }
          }

          Future<void> deleteAction() async {
            final confirm = await showDialog<bool>(
              context: context,
              builder: (_) => AlertDialog(
                title: const Text("Delete Rating"),
                content: const Text(
                    "Are you sure you want to delete this rating?"),
                actions: [
                  TextButton(
                    onPressed: () =>
                        Navigator.pop(context, false),
                    child: const Text("Cancel"),
                  ),
                  TextButton(
                    onPressed: () =>
                        Navigator.pop(context, true),
                    child: const Text(
                      "Delete",
                      style:
                      TextStyle(color: Colors.red),
                    ),
                  ),
                ],
              ),
            );

            if (confirm != true) return;

            setState(() => isLoading = true);

            final success = await ref
                .read(ratingProvider.notifier)
                .deleteRating(
              ratingId: ratingId,
              productId: productId,
            );

            setState(() => isLoading = false);

            if (success && context.mounted) {
              ref.invalidate(
                  specificProductrating(productId));
              Navigator.pop(context);
              showCustomSnackbar(
                context: context,
                message: "Rating deleted",
                type: ToastType.success,
              );
            }
          }

          return Dialog(
            backgroundColor:
            theme.colorScheme.surface,
            shape: RoundedRectangleBorder(
              borderRadius:
              BorderRadius.circular(20),
            ),
            child: Padding(
              padding:
              const EdgeInsets.all(20),
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment:
                  CrossAxisAlignment.start,
                  mainAxisSize:
                  MainAxisSize.min,
                  children: [

                    /// TITLE
                    Text(
                      "Edit Review",
                      style: theme
                          .textTheme.titleLarge
                          ?.copyWith(
                        fontWeight:
                        FontWeight.bold,
                      ),
                    ),

                    const SizedBox(height: 20),

                    /// STAR
                    Center(
                      child: StarRating(
                        rating: userRating,
                        allowHalfRating: true,
                        onRatingChanged:
                            (value) =>
                            setState(() =>
                            userRating =
                                value),
                      ),
                    ),

                    const SizedBox(height: 20),

                    /// REVIEW FIELD
                    TextField(
                      controller: reviewController,
                      maxLines: 4,
                      style: TextStyle(
                        color: theme
                            .colorScheme
                            .onSurface,
                      ),
                      decoration:
                      InputDecoration(
                        filled: true,
                        fillColor: isDark
                            ? Colors.grey.shade900
                            : Colors.grey.shade100,
                        hintText:
                        "Write your review...",
                        border:
                        OutlineInputBorder(
                          borderRadius:
                          BorderRadius.circular(
                              12),
                          borderSide:
                          BorderSide.none,
                        ),
                      ),
                    ),

                    const SizedBox(height: 20),

                    /// OLD IMAGES
                    if (oldImages.isNotEmpty) ...[
                      Text(
                        "Existing Images",
                        style: theme
                            .textTheme.bodyMedium
                            ?.copyWith(
                          fontWeight:
                          FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 8),
                      SizedBox(
                        height: 80,
                        child: ListView.builder(
                          scrollDirection:
                          Axis.horizontal,
                          itemCount:
                          oldImages.length,
                          itemBuilder:
                              (_, index) {
                            return Stack(
                              children: [
                                Container(
                                  margin:
                                  const EdgeInsets.only(
                                      right:
                                      10),
                                  width: 80,
                                  decoration:
                                  BoxDecoration(
                                    borderRadius:
                                    BorderRadius.circular(
                                        12),
                                    image:
                                    DecorationImage(
                                      image:
                                      NetworkImage(
                                          oldImages[
                                          index]),
                                      fit: BoxFit
                                          .cover,
                                    ),
                                  ),
                                ),
                                Positioned(
                                  top: 6,
                                  right: 16,
                                  child:
                                  GestureDetector(
                                    onTap:
                                        () {
                                      setState(
                                              () {
                                            oldImages
                                                .removeAt(
                                                index);
                                          });
                                    },
                                    child:
                                    Container(
                                      padding:
                                      const EdgeInsets
                                          .all(
                                          4),
                                      decoration:
                                      const BoxDecoration(
                                        color: Colors
                                            .black54,
                                        shape: BoxShape
                                            .circle,
                                      ),
                                      child:
                                      const Icon(
                                        Icons
                                            .close,
                                        size:
                                        14,
                                        color: Colors
                                            .white,
                                      ),
                                    ),
                                  ),
                                )
                              ],
                            );
                          },
                        ),
                      ),
                      const SizedBox(height: 20),
                    ],

                    /// ADD IMAGE
                    TextButton.icon(
                      onPressed: () =>
                          pickImages(setState),
                      icon: const Icon(
                          Icons.add_photo_alternate),
                      label:
                      const Text("Add Photos"),
                    ),

                    const SizedBox(height: 24),

                    /// BUTTON SECTION
                    Row(
                      children: [
                        TextButton(
                          onPressed:
                          deleteAction,
                          child: const Text(
                            "Delete",
                            style: TextStyle(
                                color:
                                Colors.red),
                          ),
                        ),
                        const Spacer(),
                        TextButton(
                          onPressed: () =>
                              Navigator.pop(
                                  context),
                          child:
                          const Text("Cancel"),
                        ),
                        const SizedBox(width: 8),
                        ElevatedButton(
                          style:
                          ElevatedButton
                              .styleFrom(
                            padding:
                            const EdgeInsets.symmetric(
                                horizontal:
                                22,
                                vertical:
                                12),
                            shape:
                            RoundedRectangleBorder(
                              borderRadius:
                              BorderRadius
                                  .circular(
                                  10),
                            ),
                          ),
                          onPressed:
                          isLoading
                              ? null
                              : submit,
                          child: isLoading
                              ? const SizedBox(
                                  height: 18,
                                  width: 18,
                                  child: Loader(size: 16),
                                )
                              : const Text("Update"),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      );
    },
  );
}
