import 'package:flutter/material.dart';

class CustomTextFormField extends StatelessWidget {
  final TextEditingController controller;
  final String? Function(String?)? validator;
  final String labelText;
  final Widget? prefixIcon;
  final TextInputType keyboardType;
  final int? maxLength;
  final Widget? suffixIcon;
  final bool obscureText;
  final bool isShowBorder;
  final int maxLine;
  final EdgeInsetsGeometry? contentPadding;
  final String? hintText;
  final Iterable<String>? autofillHints;

  // ✅ ADD THESE TWO
  final TextInputAction? textInputAction;
  final Function(String)? onFieldSubmitted;

  const CustomTextFormField({
    super.key,
    required this.controller,
    this.validator,
    required this.labelText,
    this.prefixIcon,
    this.keyboardType = TextInputType.text,
    this.maxLength,
    this.suffixIcon,
    this.obscureText = false,
    this.isShowBorder = false,
    this.maxLine = 1,
    this.contentPadding = const EdgeInsets.all(0),
    this.hintText,
    this.autofillHints,

    // ✅ ADD TO CONSTRUCTOR
    this.textInputAction,
    this.onFieldSubmitted,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    final borderColor = isDark
        ? theme.colorScheme.onSurface.withOpacity(0.2)
        : theme.dividerColor;

    final baseBorder = OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: BorderSide(color: borderColor, width: 1),
    );

    final focusedBorder = OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: BorderSide(
        color: theme.colorScheme.primary.withOpacity(0.5),
        width: 1.5,
      ),
    );

    return TextFormField(
      controller: controller,
      validator: validator,
      keyboardType: keyboardType,
      maxLength: maxLength,
      maxLines: maxLine,
      obscureText: obscureText,
      autofillHints: autofillHints,

      // ✅ PASS HERE
      textInputAction: textInputAction,
      onFieldSubmitted: onFieldSubmitted,

      style: TextStyle(
        color: theme.colorScheme.onSurface,
      ),
      decoration: InputDecoration(
        alignLabelWithHint: true,
        contentPadding: contentPadding == const EdgeInsets.all(0) ? const EdgeInsets.symmetric(horizontal: 16, vertical: 16) : contentPadding,
        counterText: "",
        prefixIcon: prefixIcon,
        labelText: labelText,
        hintText: hintText,
        suffixIcon: suffixIcon,
        labelStyle: TextStyle(
          color: theme.colorScheme.onSurface.withOpacity(0.6),
          fontWeight: FontWeight.w400,
        ),
        hintStyle: TextStyle(
          color: theme.colorScheme.onSurface.withOpacity(0.4),
        ),
        filled: true,
        fillColor: theme.inputDecorationTheme.fillColor ?? theme.colorScheme.surface,
        border: baseBorder,
        focusedBorder: focusedBorder,
        enabledBorder: baseBorder,
      ),
    );
  }
}
