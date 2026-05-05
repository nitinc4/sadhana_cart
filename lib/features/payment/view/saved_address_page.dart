import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sadhana_cart/core/colors/app_color.dart';
import 'package:sadhana_cart/core/widgets/custom_elevated_button.dart';
import 'package:sadhana_cart/core/widgets/custom_ratio_button.dart';
import 'package:sadhana_cart/features/profile/widget/address/view model/address_notifier.dart';
import 'package:sadhana_cart/features/profile/widget/address/widget/add_address_page.dart';
import 'package:sadhana_cart/core/disposable/disposable.dart';

class SavedAddressPage extends ConsumerStatefulWidget {
  const SavedAddressPage({super.key});

  @override
  ConsumerState<SavedAddressPage> createState() => _SavedAddressPageState();
}

class _SavedAddressPageState extends ConsumerState<SavedAddressPage> {
  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      ref.read(addressprovider.notifier).updateAddress();
    });
  }

  @override
  Widget build(BuildContext context) {
    // final theme = Theme.of(context);
    final addressState = ref.watch(addressprovider);
    final currentIndex = ref.watch(addressRadioButtonProvider);

    return Scaffold(
      backgroundColor: Colors.grey.shade50,
      appBar: AppBar(
        title: const Text("Saved Addresses", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
        backgroundColor: AppColor.primaryColor,
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: addressState.isLoading
          ? const Center(child: CircularProgressIndicator())
          : addressState.addresses.isEmpty
              ? _buildEmptyState()
              : ListView.builder(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  itemCount: addressState.addresses.length,
                  itemBuilder: (context, index) {
                    final address = addressState.addresses[index];
                    return Container(
                      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: currentIndex == index ? AppColor.primaryColor : Colors.grey.shade200),
                        boxShadow: [
                          if (currentIndex == index)
                            BoxShadow(color: AppColor.primaryColor.withOpacity(0.1), blurRadius: 4, spreadRadius: 1)
                        ],
                      ),
                      child: ListTile(
                        onTap: () {
                          ref.read(addressRadioButtonProvider.notifier).state = index;
                        },
                        contentPadding: const EdgeInsets.all(16),
                        title: Row(
                          children: [
                            Icon(Icons.location_on, size: 18, color: AppColor.primaryColor),
                            const SizedBox(width: 8),
                            Text(address.title ?? "Address", style: const TextStyle(fontWeight: FontWeight.bold)),
                          ],
                        ),
                        subtitle: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const SizedBox(height: 8),
                            Text(address.name ?? "", style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Colors.black)),
                            const SizedBox(height: 4),
                            Text("${address.streetName}, ${address.city}, ${address.state} - ${address.pinCode}", style: TextStyle(color: Colors.grey.shade700, fontSize: 13)),
                            const SizedBox(height: 8),
                            Text("Phone: ${address.phoneNumber}", style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
                          ],
                        ),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                              onPressed: () async {
                                final edited = await Navigator.push(
                                  context,
                                  MaterialPageRoute(builder: (_) => AddAddressPage(address: address)),
                                );
                                if (edited == true) {
                                  ref.read(addressprovider.notifier).updateAddress();
                                }
                              },
                              icon: const Icon(Icons.edit_outlined, color: Colors.blue),
                            ),
                            CustomRatioButton<int>(
                              value: index,
                              groupValue: currentIndex,
                              onChanged: (val) {
                                ref.read(addressRadioButtonProvider.notifier).state = val!;
                              },
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
      bottomNavigationBar: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(color: Colors.white, border: Border(top: BorderSide(color: Colors.grey.shade200))),
        child: CustomElevatedButton(
          onPressed: () {
            Navigator.push(context, MaterialPageRoute(builder: (_) => const AddAddressPage()));
          },
          child: const Text("Add New Address", style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white)),
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.location_off_outlined, size: 80, color: Colors.grey.shade300),
          const SizedBox(height: 16),
          const Text("No Saved Addresses Found", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
          const SizedBox(height: 8),
          const Text("Please add an address to continue", style: TextStyle(color: Colors.grey)),
        ],
      ),
    );
  }
}
