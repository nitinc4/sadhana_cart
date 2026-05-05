import 'package:flutter/material.dart';

class CustomCheckBox extends StatelessWidget {
  final bool value;
  final void Function(bool?)? onChanged;
  const CustomCheckBox({super.key, required this.value, this.onChanged});

  @override
  Widget build(BuildContext context) {
    return Checkbox(
      checkColor: Theme.of(context).colorScheme.onPrimary,
      activeColor: Theme.of(context).colorScheme.primary,
      value: value,
      onChanged: onChanged,
    );
  }
}
