import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sadhana_cart/core/skeletonizer/rating_tile_loader.dart';
import 'package:sadhana_cart/features/profile/widget/address/model/address_model.dart';
import 'package:sadhana_cart/features/profile/widget/address/view%20model/address_notifier.dart';
import 'package:sadhana_cart/features/profile/widget/address/widget/add_address_page.dart';
import 'package:sadhana_cart/core/disposable/disposable.dart';

class OrderAddress extends ConsumerStatefulWidget {
  const OrderAddress({super.key});

  @override
  ConsumerState<OrderAddress> createState() => _OrderAddressState();
}

class _OrderAddressState extends ConsumerState<OrderAddress> {
  AddressModel? addressModel;
  @override
  Widget build(BuildContext context) {
    final address = ref.watch(addressprovider);
    final selectedIndex = ref.watch(addressRadioButtonProvider);

    if (address.isLoading) {
      return const RatingTileLoader();
    }

    if (address.addresses.isEmpty) {
      // Show a helpful prompt with a button to add an address
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'No saved address found',
              style: Theme.of(context).textTheme.bodyLarge,
            ),
            const SizedBox(height: 12),
            ElevatedButton.icon(
              icon: const Icon(Icons.add_location_alt_outlined),
              label: const Text('Add Address'),
              onPressed: () async {
                await Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const AddAddressPage()),
                );

                // Refresh provider and pick the last added address if any
                await ref.read(addressprovider.notifier).updateAddress();
                final refreshed = ref.read(addressprovider);
                if (refreshed.addresses.isNotEmpty) {
                  setState(() {
                    addressModel = refreshed.addresses.last;
                  });
                }
              },
            ),
          ],
        ),
      );
    }

    final displayAddress = (selectedIndex < address.addresses.length) 
        ? address.addresses[selectedIndex] 
        : (address.addresses.isNotEmpty ? address.addresses.first : null);

    if (displayAddress == null) return const SizedBox.shrink();

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(
                  displayAddress.title ?? "",
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                ),
              ),
              const Icon(Icons.check_circle, color: Colors.green, size: 20),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            "${displayAddress.streetName}, ${displayAddress.city}, ${displayAddress.state} - ${displayAddress.pinCode}",
            style: TextStyle(color: Colors.grey.shade800, fontSize: 14, height: 1.4),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              const Icon(Icons.phone_outlined, size: 14, color: Colors.grey),
              const SizedBox(width: 8),
              Text(
                displayAddress.phoneNumber.toString(),
                style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
