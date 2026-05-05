import 'package:flutter/material.dart';

class CustomSwitchTile extends StatelessWidget {
  final String title;
  final bool value;
  final void Function(bool)? onChanged;
  const CustomSwitchTile({
    super.key,
    required this.value,
    this.onChanged,
    required this.title,
  });

  @override
  Widget build(BuildContext context) {
    return SwitchListTile(
      value: value,
      onChanged: onChanged,
      activeColor: Theme.of(context).colorScheme.secondary,
      thumbColor: WidgetStateProperty.all<Color>(Theme.of(context).colorScheme.onPrimary),
      inactiveTrackColor: Theme.of(context).dividerColor,
      title: Text(
        title,
        style: TextStyle(color: Theme.of(context).textTheme.bodyMedium?.color),
      ),
    );
  }
}
