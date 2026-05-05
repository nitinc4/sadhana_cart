import 'package:flutter/material.dart';

class CustomElevatedButton extends StatelessWidget {
  final Widget child;
  final VoidCallback? onPressed;
  final Color? color;

  const CustomElevatedButton({
    super.key,
    required this.child,
    this.onPressed, // ✅ removed required
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return SizedBox(
      width: double.infinity,
      height: 56, // Standard material button height for prominence
      child: ElevatedButton(
        style: ElevatedButton.styleFrom(
          backgroundColor: color ?? theme.colorScheme.primary,
          foregroundColor: theme.colorScheme.onPrimary,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(8),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 16),
        ),
        onPressed: onPressed, // ✅ can be null (disabled state)
        child: DefaultTextStyle.merge(
          style: (theme.textTheme.labelLarge ?? const TextStyle(fontSize: 16, fontWeight: FontWeight.w600)).copyWith(
            color: theme.colorScheme.onPrimary,
          ),
          child: child,
        ),
      ),
    );
  }
}

const TextStyle customElevatedButtonTextStyle = TextStyle(
  fontSize: 16,
  fontWeight: FontWeight.bold,
  color: Colors.white,
);
