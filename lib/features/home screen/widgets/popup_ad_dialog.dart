import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:sadhana_cart/core/common%20model/popup/popup_model.dart';
import 'package:sadhana_cart/core/colors/app_color.dart';

class PopupAdDialog extends StatelessWidget {
  final PopupModel popup;

  const PopupAdDialog({super.key, required this.popup});

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.all(20),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: Container(
          color: Theme.of(context).cardColor,
          child: Column(
            mainAxisSize: MainAxisSize.min, // Hug content tightly to avoid empty space
            children: [
              // 1. Image section with Close Button overlay
              Stack(
                children: [
                  if (popup.imageUrl.isNotEmpty)
                    CachedNetworkImage(
                      imageUrl: popup.imageUrl,
                      fit: BoxFit.fitWidth, // Dynamically fits width without hardcoded height
                      width: double.infinity,
                      placeholder: (context, url) => const SizedBox(
                        height: 200,
                        child: Center(child: CircularProgressIndicator()),
                      ),
                      errorWidget: (context, url, error) => const SizedBox(
                        height: 200,
                        child: Icon(Icons.error),
                      ),
                    )
                  else
                    const SizedBox(height: 100),

                  // Close Button
                  Positioned(
                    top: 8,
                    right: 8,
                    child: InkWell(
                      onTap: () => Navigator.of(context).pop(),
                      child: Container(
                        padding: const EdgeInsets.all(6),
                        decoration: const BoxDecoration(
                          color: Colors.black54,
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.close,
                          color: Colors.white,
                          size: 20,
                        ),
                      ),
                    ),
                  ),
                ],
              ),

              // 2. Text and Button section
              Container(
                padding: const EdgeInsets.all(20),
                width: double.infinity,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    if (popup.title.isNotEmpty) ...[
                      Text(
                        popup.title,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 12),
                    ],
                    if (popup.description.isNotEmpty) ...[
                      Text(
                        popup.description,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 14,
                          color: Theme.of(context).textTheme.bodyMedium?.color?.withOpacity(0.8) ?? Colors.grey.shade800,
                          height: 1.4,
                        ),
                      ),
                      const SizedBox(height: 24),
                    ],
                    if (popup.buttonText.isNotEmpty)
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColor.primaryColor,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(8),
                            ),
                          ),
                          onPressed: () {
                            Navigator.of(context).pop(); // Close dialog
                            if (popup.buttonLink.isNotEmpty) {
                              try {
                                Navigator.of(context).pushNamed(popup.buttonLink);
                              } catch (_) {}
                            }
                          },
                          child: Text(
                            popup.buttonText,
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
