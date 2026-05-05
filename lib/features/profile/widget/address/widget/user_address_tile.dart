import 'package:flutter/material.dart';
import 'package:sadhana_cart/features/profile/widget/address/model/address_model.dart';

class UserAddressTile extends StatelessWidget {
  final AddressModel address;
  final EdgeInsetsGeometry? margin;
  final double? height;

  const UserAddressTile({
    super.key,
    required this.address,
    this.margin = const EdgeInsets.all(16),
    this.height,
  });

  // Map stored int to CONSTANT icons (adjust to your encoding)
  Icon _mapAddressIcon(int? iconCode) {
    switch (iconCode) {
      case 0: // home
        return const Icon(Icons.home, size: 40);
      case 1: // work
        return const Icon(Icons.work, size: 40);
      case 2: // other
        return const Icon(Icons.location_on, size: 40);
      default:
        return const Icon(Icons.location_on_outlined, size: 40);
    }
  }

  @override
  Widget build(BuildContext context) {
    final Size size = MediaQuery.of(context).size;

    return Container(
      margin: margin,
      padding: const EdgeInsets.all(12),
      height: height ?? size.height * 0.15,
      width: size.width,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12), color: Theme.of(context).colorScheme.surface,
        boxShadow: [
          BoxShadow(
            color: Theme.of(context).shadowColor.withOpacity(0.08),
            blurRadius: 5,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ListTile(
            // Use constant icon mapping instead of dynamic IconData
            leading: _mapAddressIcon(address.icon),
            title: Text(address.title ?? ""),
            subtitle: Text(address.city),
          ),
          Padding(
            padding: const EdgeInsets.only(left: 20),
            child: Text(
              "${address.streetName} ${address.city}, ${address.state},",
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: Theme.of(context).textTheme.bodySmall?.color?.withOpacity(0.75),
                fontSize: 16,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
