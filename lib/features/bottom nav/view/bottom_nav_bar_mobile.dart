import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sadhana_cart/features/bottom%20nav/model/bottom_nav_model.dart';
import 'package:sadhana_cart/l10n/app_localizations.dart';
import 'package:sadhana_cart/features/bottom%20nav/view%20model/bottom_view_model.dart';
import 'package:stylish_bottom_bar/stylish_bottom_bar.dart';

class BottomNavBarMobile extends ConsumerWidget {
  const BottomNavBarMobile({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final currentIndex = ref.watch(bottomNavigationBarIndex);

    final theme = Theme.of(context);
    final bottomBg = theme.colorScheme.surface;
    final onSurface = theme.colorScheme.onSurface;
    final primary = theme.colorScheme.primary;

    final bottomBarItems = [
      BottomBarItem(
        icon: Icon(Icons.home, color: onSurface),
        title: Text(AppLocalizations.of(context)!.home, style: TextStyle(color: onSurface)),
        selectedColor: primary,
        selectedIcon: Icon(Icons.home, color: primary),
      ),
      BottomBarItem(
        icon: Icon(Icons.category, color: onSurface),
        title: Text(AppLocalizations.of(context)!.categories, style: TextStyle(color: onSurface)),
        selectedColor: primary,
        selectedIcon: Icon(Icons.category, color: primary),
      ),
      BottomBarItem(
        icon: Icon(Icons.shopping_bag, color: onSurface),
        title: Text(AppLocalizations.of(context)!.cart, style: TextStyle(color: onSurface)),
        selectedColor: primary,
        selectedIcon: Icon(Icons.shopping_bag, color: primary),
      ),
      BottomBarItem(
        icon: Icon(Icons.person, color: onSurface),
        title: Text(AppLocalizations.of(context)!.profile, style: TextStyle(color: onSurface)),
        selectedColor: primary,
        selectedIcon: Icon(Icons.person, color: primary),
      ),
    ];

    return Scaffold(
      bottomNavigationBar: StylishBottomBar(
        borderRadius: BorderRadius.zero, // no rounded corners
        backgroundColor: bottomBg,
        currentIndex: currentIndex,
        items: bottomBarItems,
        option: AnimatedBarOptions(iconStyle: IconStyle.animated),
        onTap: (int index) {
          ref.read(bottomNavigationBarIndex.notifier).state = index;
        },
      ),
      body: bottomPages[currentIndex],
    );
  }
}
