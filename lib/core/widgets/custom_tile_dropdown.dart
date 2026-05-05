import 'package:flutter/material.dart';

class CustomTileDropdown extends StatelessWidget {
  final String title;
  final Widget value;
  final bool initiallyExpanded;
  const CustomTileDropdown({
    super.key,
    required this.title,
    required this.value,
    this.initiallyExpanded = false,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ExpansionTile(
      collapsedBackgroundColor: Colors.transparent,
      shape: const RoundedRectangleBorder(side: BorderSide.none),
      initiallyExpanded: initiallyExpanded,
      title: Text(
        title,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
      ),
      children: [Padding(padding: const EdgeInsets.all(10.0), child: value)],
    );
  }
}
