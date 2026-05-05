import 'package:flutter/material.dart';

class CustomTextButton extends StatelessWidget {
  final String text;
  final VoidCallback onPressed;
  final TextDecoration? textDecoration;
  final Color? color;
  const CustomTextButton({
    super.key,
    required this.text,
    required this.onPressed,
    this.textDecoration,
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final buttonColor = color ?? theme.colorScheme.primary;
    
    return TextButton(
      onPressed: onPressed,
      style: TextButton.styleFrom(
        foregroundColor: buttonColor,
      ),
      child: Text(
        text,
        style: TextStyle(
          color: buttonColor,
          decoration: textDecoration,
        ),
      ),
    );
  }
}
