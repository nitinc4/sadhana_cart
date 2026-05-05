import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sadhana_cart/core/widgets/custom_text_button.dart';
import 'package:sadhana_cart/features/profile/widget/address/view model/address_notifier.dart';
import 'package:sadhana_cart/features/profile/widget/address/widget/address_loader_page.dart';
import 'package:sadhana_cart/features/profile/widget/address/widget/edit_address_page.dart';
import 'package:sadhana_cart/l10n/app_localizations.dart';

class UserAddressData extends ConsumerStatefulWidget {
  const UserAddressData({super.key});

  @override
  ConsumerState<UserAddressData> createState() => _UserAddressDataState();
}

class _UserAddressDataState extends ConsumerState<UserAddressData> {
  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      ref.read(addressprovider.notifier).updateAddress();
    });
  }

  // Map stored int to a themed leading widget so icons remain visible in dark mode
  Widget _mapAddressIcon(int? iconCode, BuildContext context) {
    final theme = Theme.of(context);
    final iconColor = theme.colorScheme.onSurface;
    final bg = theme.colorScheme.primary.withOpacity(0.12);
    switch (iconCode) {
      case 0: // home
        return CircleAvatar(backgroundColor: bg, child: Icon(Icons.home, size: 20, color: iconColor));
      case 1: // work
        return CircleAvatar(backgroundColor: bg, child: Icon(Icons.work, size: 20, color: iconColor));
      case 2: // other
        return CircleAvatar(backgroundColor: bg, child: Icon(Icons.location_on, size: 20, color: iconColor));
      default:
        return CircleAvatar(backgroundColor: bg, child: Icon(Icons.location_on_outlined, size: 20, color: iconColor));
    }
  }

  @override
  Widget build(BuildContext context) {
    final addressState = ref.watch(addressprovider);
    final Size size = MediaQuery.of(context).size;

    // Theme-aware values
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final cardColor = isDark ? theme.colorScheme.surfaceVariant : theme.cardColor;
    final shadowColor = isDark ? Colors.black.withOpacity(0.6) : Colors.grey.shade300;
    final titleStyle = theme.textTheme.bodyLarge?.copyWith(color: theme.colorScheme.onSurface) ?? TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: theme.colorScheme.onSurface);
    final subtitleStyle = theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurface.withOpacity(0.9));
    final addressLineStyle = theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurface.withOpacity(0.8)) ?? TextStyle(color: theme.colorScheme.onSurface.withOpacity(0.8), fontSize: 16, fontWeight: FontWeight.w600);

    if (addressState.isLoading) {
      return const AddressLoaderPage();
    }

    if (addressState.error != null) {
      final errorPrefix = AppLocalizations.of(context)?.error ?? 'Error: ';
      return Center(child: Text('$errorPrefix${addressState.error}'));
    }

    if (addressState.addresses.isEmpty) {
      return Center(child: Text(AppLocalizations.of(context)!.noAddressFound));
    }

    return ListView.builder(
      itemCount: addressState.addresses.length,
      shrinkWrap: true,
      physics: const AlwaysScrollableScrollPhysics(),
      itemBuilder: (context, index) {
        final address = addressState.addresses[index];

        return Container(
          margin: const EdgeInsets.all(12),
          padding: const EdgeInsets.all(12),
          height: size.height * 0.15,
          width: size.width,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            color: cardColor,
            boxShadow: [
              BoxShadow(
                color: shadowColor,
                blurRadius: isDark ? 8 : 5,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ListTile(
                // use themed leading widget so icon contrasts with card
                leading: _mapAddressIcon(address.icon, context),
                title: Text(address.title ?? "", style: titleStyle),
                subtitle: Text(address.city, style: subtitleStyle),
                trailing: CustomTextButton(
                  // show "Edit Address" explicitly (avoid missing localization key)
                  text: 'Edit Address',
                  textDecoration: TextDecoration.underline,
                  color: theme.colorScheme.primary,
                  onPressed: () async {
                    // Use Navigator.push so we can await the result and refresh the list when edit completes
                    await Navigator.push(
                      context,
                      MaterialPageRoute(builder: (context) => EditAddressPage(address: address)),
                    );
                    // After returning from edit, refresh addresses so the updated data appears immediately
                    await ref.read(addressprovider.notifier).updateAddress();
                  },
                ),
              ),
              Padding(
                padding: const EdgeInsets.only(left: 20),
                child: Text(
                  "${address.streetName} ${address.city}, ${address.state},",
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: addressLineStyle,
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
