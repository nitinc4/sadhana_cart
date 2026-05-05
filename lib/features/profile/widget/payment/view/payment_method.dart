import 'package:flutter/material.dart';
import 'package:sadhana_cart/core/helper/navigation_helper.dart';
import 'package:sadhana_cart/core/widgets/custom_text_button.dart';
import 'package:sadhana_cart/features/profile/widget/payment/view model/list_wallet_page.dart';
import 'package:sadhana_cart/features/profile/widget/payment/widget/add_payment_method.dart';
import 'package:sadhana_cart/features/profile/widget/payment/view model/manage_card_page.dart';

class PaymentMethod extends StatelessWidget {
  const PaymentMethod({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        centerTitle: true,
        title: Text(
          "Payment Method",
          style: theme.appBarTheme.titleTextStyle ??
              const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
        ),
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 16),

          /// HEADER ROW
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  "Saved Cards",
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),

                /// ➕ ADD CARD
                CustomTextButton(
                  text: "Add New +",
                  onPressed: () => navigateTo(
                    context: context,
                    screen: const AddPaymentMethod(),
                  ),
                  color: theme.colorScheme.primary,
                ),
              ],
            ),
          ),

          const SizedBox(height: 12),

          /// CARD VIEW ONLY
          const ListWalletPage(),

          const SizedBox(height: 16),

          /// MANAGE BUTTON
          Center(
            child: OutlinedButton.icon(
              icon: const Icon(Icons.settings),
              label: const Text("Manage Cards"),
              onPressed: () {
                navigateTo(
                  context: context,
                  screen: const ManageWalletPage(),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
