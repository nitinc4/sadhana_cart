import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sadhana_cart/features/profile/widget/payment/service/wallet_service.dart';
import 'package:sadhana_cart/features/profile/widget/payment/view model/wallet_notifier.dart';

class ManageWalletPage extends ConsumerWidget {
  const ManageWalletPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final walletData = ref.watch(walletStateProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          "Saved Cards",
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        centerTitle: true,
      ),

      body: walletData.wallet.isEmpty
          ? const Center(child: Text("No cards saved"))
          : ListView.builder(
        itemCount: walletData.wallet.length,
        itemBuilder: (context, index) {
          final wallet = walletData.wallet[index];

          return Card(
            margin:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: ListTile(
              /// 🔥 NO IMAGE – JUST ICON
              leading: const Icon(
                Icons.credit_card,
                size: 28,
              ),

              title: Text(
                wallet.cardHolderName,
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),

              subtitle: Text(
                "${wallet.maskedNumber} • Exp ${wallet.expiryDate}",
              ),

              trailing: PopupMenuButton<String>(
                onSelected: (value) {
                  if (value == 'rename') {
                    _renameCard(context, ref, wallet);
                  } else if (value == 'delete') {
                    _deleteCard(context, ref, wallet.cardId);
                  }
                },
                itemBuilder: (context) => const [
                  PopupMenuItem(
                    value: 'rename',
                    child: Text("Rename"),
                  ),
                  PopupMenuItem(
                    value: 'delete',
                    child: Text(
                      "Delete",
                      style: TextStyle(color: Colors.red),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  /// ----------------------------
  /// RENAME CARD (SAFE)
  /// ----------------------------
  Future<void> _renameCard(
      BuildContext context,
      WidgetRef ref,
      dynamic wallet,
      ) async {
    final controller =
    TextEditingController(text: wallet.cardHolderName);

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text("Rename Card"),
        content: TextField(
          controller: controller,
          decoration:
          const InputDecoration(labelText: "Card Holder Name"),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text("Cancel"),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text("Save"),
          ),
        ],
      ),
    );

    if (confirmed == true && controller.text.trim().isNotEmpty) {
      await WalletCardService.updateCardName(
        cardId: wallet.cardId,
        cardHolderName: controller.text.trim(),
      );

      ref.read(walletStateProvider.notifier).fetchWallet();
    }
  }

  /// ----------------------------
  /// DELETE CARD
  /// ----------------------------
  Future<void> _deleteCard(
      BuildContext context,
      WidgetRef ref,
      String cardId,
      ) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text("Delete Card"),
        content:
        const Text("Are you sure you want to delete this card?"),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text("Cancel"),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text("Delete"),
          ),
        ],
      ),
    );

    if (confirm == true) {
      await WalletCardService.deleteWallet(
        cardId: cardId,
        ref: ref,
      );

      ref.read(walletStateProvider.notifier).fetchWallet();
    }
  }
}
