import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:sadhana_cart/core/widgets/loader.dart';

class RatingTile extends StatelessWidget {
  final String? imageUrl;
  final String name;
  final double rating;
  final String review;
  final List<String> reviewImages;
  final bool showEdit;
  final VoidCallback? onEdit;

  const RatingTile({
    super.key,
    required this.imageUrl,
    required this.name,
    required this.rating,
    required this.review,
    this.reviewImages = const [],
    this.showEdit = false,
    this.onEdit,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    final bool isNetwork = imageUrl != null &&
        imageUrl!.isNotEmpty &&
        imageUrl!.startsWith('http');

    final ImageProvider avatar = isNetwork
        ? NetworkImage(imageUrl!)
        : const AssetImage('assets/images/noprofile.jpg');

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: theme.dividerColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          /// TOP ROW
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              CircleAvatar(
                radius: 18,
                backgroundImage: avatar,
              ),
              const SizedBox(width: 10),

              /// NAME + STARS
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.bodyLarge?.copyWith(
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        Row(
                          children: [
                            Icon(
                              Icons.star,
                              size: 14,
                              color: theme.colorScheme.secondary,
                            ),
                            const SizedBox(width: 2),
                            Text(
                              rating.toStringAsFixed(1),
                              style: theme.textTheme.bodySmall?.copyWith(
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),

                    const SizedBox(height: 2),

                    Row(
                      children: List.generate(
                        5,
                            (index) => Icon(
                          index < rating.round()
                              ? Icons.star
                              : Icons.star_border,
                          size: 14,
                          color: theme.colorScheme.secondary,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),

          const SizedBox(height: 8),

          /// REVIEW TEXT
          Text(
            review,
            style: theme.textTheme.bodyMedium?.copyWith(height: 1.4),
          ),

          /// REVIEW IMAGES
          if (reviewImages.isNotEmpty) ...[
            const SizedBox(height: 12),
            SizedBox(
              height: 100,
              child: ListView.builder(
                scrollDirection: Axis.horizontal,
                itemCount: reviewImages.length,
                itemBuilder: (context, index) {
                  final imageUrl = reviewImages[index];

                  return GestureDetector(
                    onTap: () => _openImagePreview(
                        context, reviewImages, index),
                    child: Container(
                      margin: const EdgeInsets.only(right: 8),
                      width: 100,
                      height: 100,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(8),
                        border:
                        Border.all(color: theme.dividerColor),
                      ),
                      child: ClipRRect(
                        borderRadius:
                        BorderRadius.circular(8),
                        child: CachedNetworkImage(
                          imageUrl: imageUrl,
                          fit: BoxFit.cover,
                          placeholder: (context, url) => const Center(child: Loader(size: 16)),
                          errorWidget:
                              (context, url, error) =>
                          const Icon(
                            Icons.broken_image,
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ],

          /// EDIT BUTTON
          if (showEdit) ...[
            const SizedBox(height: 6),
            Align(
              alignment: Alignment.centerRight,
              child: InkWell(
                onTap: onEdit,
                child: Text(
                  "Edit",
                  style: theme.textTheme.bodySmall
                      ?.copyWith(
                    color: theme.colorScheme.primary,
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  /// ---------------- FULL SCREEN IMAGE PREVIEW ----------------

  void _openImagePreview(
      BuildContext context,
      List<String> images,
      int initialIndex,
      ) {
    showDialog(
      context: context,
      builder: (_) {
        return Dialog(
          backgroundColor: Colors.black,
          insetPadding: EdgeInsets.zero,
          child: Stack(
            children: [
              PageView.builder(
                controller:
                PageController(initialPage: initialIndex),
                itemCount: images.length,
                itemBuilder: (context, index) {
                  return InteractiveViewer(
                    child: Center(
                      child: CachedNetworkImage(
                        imageUrl: images[index],
                        fit: BoxFit.contain,
                      ),
                    ),
                  );
                },
              ),
              Positioned(
                top: 40,
                right: 20,
                child: IconButton(
                  icon: const Icon(
                    Icons.close,
                    color: Colors.white,
                    size: 28,
                  ),
                  onPressed: () =>
                      Navigator.pop(context),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
