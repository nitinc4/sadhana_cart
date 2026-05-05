import 'package:flutter/material.dart';
import 'package:sadhana_cart/core/colors/app_color.dart';

class CustomSearchBar extends StatelessWidget {
  final String hintText;
  final void Function(String)? onChanged;
  final void Function()? onTap;
  final TextEditingController? controller;
  final FocusNode? focusNode;
  final Color? backgroundColor;
  final Color? iconColor;
  final double borderRadius;
  final EdgeInsetsGeometry padding;
  final double elevation;
  final bool showBorder;
  final Widget? prefixIcon;
  final Widget? suffixIcon;

  const CustomSearchBar({
    super.key,
    this.hintText = 'Search',
    this.onChanged,
    this.onTap,
    this.controller,
    this.focusNode,
    this.backgroundColor,
    this.iconColor,
    this.borderRadius = 30.0,
    this.padding = const EdgeInsets.symmetric(horizontal: 20),
    this.elevation = 2,
    this.showBorder = false,
    this.prefixIcon,
    this.suffixIcon,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final background = backgroundColor ?? theme.colorScheme.surface;
    final icon = iconColor ?? (theme.brightness == Brightness.dark ? Colors.grey[400]! : Colors.grey[600]!);

    return Material(
      elevation: elevation,
      shadowColor: theme.brightness == Brightness.dark ? Colors.black45 : Colors.black12,
      borderRadius: BorderRadius.circular(borderRadius),
      child: TextField(
        controller: controller,
        focusNode: focusNode,
        onChanged: onChanged,
        onTap: onTap,
        style: TextStyle(fontSize: 16, color: theme.colorScheme.onSurface),
        decoration: InputDecoration(
          hintText: hintText,
          hintStyle: TextStyle(color: icon),
          prefixIcon: prefixIcon ?? Icon(Icons.search, color: icon),
          suffixIcon: suffixIcon,
          filled: true,
          fillColor: background,
          contentPadding: padding,
          border: showBorder
              ? OutlineInputBorder(
                  borderRadius: BorderRadius.circular(borderRadius),
                  borderSide: const BorderSide(
                    color: AppColor.onboardButtonColor,
                    width: 1.2,
                  ),
                )
              : OutlineInputBorder(
                  borderRadius: BorderRadius.circular(borderRadius),
                  borderSide: BorderSide.none,
                ),
          focusedBorder: showBorder
              ? OutlineInputBorder(
                  borderRadius: BorderRadius.circular(borderRadius),
                  borderSide: const BorderSide(
                    color: AppColor.onboardButtonColor,
                    width: 1.2,
                  ),
                )
              : OutlineInputBorder(
                  borderRadius: BorderRadius.circular(borderRadius),
                  borderSide: BorderSide.none,
                ),

          enabledBorder: showBorder
              ? OutlineInputBorder(
                  borderRadius: BorderRadius.circular(borderRadius),
                  borderSide: const BorderSide(
                    color: AppColor.onboardButtonColor,
                    width: 1.2,
                  ),
                )
              : OutlineInputBorder(
                  borderRadius: BorderRadius.circular(borderRadius),
                  borderSide: BorderSide.none,
                ),
        ),
      ),
    );
  }
}
