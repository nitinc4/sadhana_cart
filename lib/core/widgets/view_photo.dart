import 'package:flutter/material.dart';
import 'package:photo_view/photo_view.dart';
import 'package:sadhana_cart/core/helper/extension_helper.dart';

class ViewPhoto extends StatelessWidget {
  final String imageUrl;
  const ViewPhoto({super.key, required this.imageUrl});

  @override
  Widget build(BuildContext context) {
    return PhotoView(imageProvider: ExtensionHelper.getImageProvider(imageUrl));
  }
}
