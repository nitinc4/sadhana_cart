import 'package:flutter/material.dart';
import 'package:lottie/lottie.dart';

class Loader extends StatelessWidget {
  final double size;
  const Loader({super.key, this.size = 36});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: Lottie.asset(
        'assets/lottie/circle-loading.json',
        width: size,
        height: size,
        repeat: true,
        animate: true,
        fit: BoxFit.contain,
      ),
    );
  }
}
