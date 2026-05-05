import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:intl/intl.dart';
import 'package:sadhana_cart/core/widgets/loader.dart';
import 'package:sadhana_cart/features/wallet/provider/wallet_provider.dart';
import 'package:sadhana_cart/l10n/app_localizations.dart';

class WalletPage extends ConsumerWidget {
  const WalletPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final walletAsync = ref.watch(walletProvider);
    final user = FirebaseAuth.instance.currentUser;

    final theme = Theme.of(context);
    final cs = theme.colorScheme;

    return Scaffold(
      backgroundColor: cs.surface,

      /// ✅ PROFESSIONAL APP BAR (Same as PaymentMethod)
      appBar: AppBar(
        centerTitle: true,
        elevation: 0,
        backgroundColor: theme.appBarTheme.backgroundColor ?? cs.surface,
        foregroundColor: theme.appBarTheme.foregroundColor ?? cs.primary,
        title: Text(
          AppLocalizations.of(context)!.wallet,
          style: theme.appBarTheme.titleTextStyle ??
              const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
        ),
        leading: IconButton(
          icon: Icon(
            Icons.arrow_back_ios_new_rounded,
            color: theme.appBarTheme.foregroundColor ?? cs.primary,
          ),
          onPressed: () => Navigator.pop(context),
        ),
      ),

      body: user == null
          ? Center(
        child: Text(
          "Please login to view wallet",
          style: TextStyle(color: cs.onSurface),
        ),
      )
          : walletAsync.when(
        loading: () => const Center(child: Loader()),
        error: (e, _) => Center(
          child: Text(
            AppLocalizations.of(context)!.error + e.toString(),
            style: TextStyle(color: cs.error),
          ),
        ),
        data: (coins) {
          return Column(
            children: [
              _walletHeader(context, coins),
              const SizedBox(height: 20),

              /// Wallet History Title
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    AppLocalizations.of(context)!.walletHistory,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 12),

              /// Wallet History List
              Expanded(
                child: StreamBuilder<QuerySnapshot>(
                  stream: FirebaseFirestore.instance
                      .collection("users")
                      .doc(user.uid)
                      .collection("wallet_transactions")
                      .orderBy("createdAt", descending: true)
                      .snapshots(),
                  builder: (context, snapshot) {
                    if (!snapshot.hasData) {
                      return const Center(child: Loader());
                    }

                    if (snapshot.data!.docs.isEmpty) {
                      return Center(
                        child: Text(
                          AppLocalizations.of(context)!
                              .noWalletTransactions,
                          style: TextStyle(color: cs.onSurface),
                        ),
                      );
                    }

                    return ListView.builder(
                      padding: const EdgeInsets.all(16),
                      itemCount: snapshot.data!.docs.length,
                      itemBuilder: (context, index) {
                        final data = snapshot.data!.docs[index]
                            .data() as Map<String, dynamic>;

                        final isCredit = data['type'] == 'credit';

                        final timestamp =
                        data['createdAt'] as Timestamp?;
                        final formattedDate = timestamp != null
                            ? DateFormat('dd MMM yyyy, hh:mm a')
                            .format(timestamp.toDate())
                            : "--";

                        return _walletTile(
                          context,
                          title: data['reason'] ?? '',
                          date: formattedDate,
                          amount: data['coins'] ?? 0,
                          isCredit: isCredit,
                        );
                      },
                    );
                  },
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  /// ============================
  /// WALLET HEADER CARD
  /// ============================
  Widget _walletHeader(BuildContext context, int coins) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.all(16),
      padding: const EdgeInsets.symmetric(vertical: 28),
      decoration: BoxDecoration(
        color: cs.primary,
        borderRadius: BorderRadius.circular(22),
        boxShadow: [
          BoxShadow(
            color: cs.primary.withOpacity(0.3),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        children: [
          Icon(Icons.account_balance_wallet,
              color: cs.onPrimary, size: 32),
          const SizedBox(height: 12),
          Text(
            "Wallet Balance",
            style: theme.textTheme.titleMedium?.copyWith(
              color: cs.onPrimary,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 14),
          Text(
            "₹ $coins",
            style: theme.textTheme.displaySmall?.copyWith(
              color: cs.onPrimary,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            "1 Coin = ₹1",
            style: theme.textTheme.bodySmall?.copyWith(
              color: cs.onPrimary.withOpacity(0.85),
            ),
          ),
        ],
      ),
    );
  }

  /// ============================
  /// WALLET HISTORY TILE
  /// ============================
  Widget _walletTile(
      BuildContext context, {
        required String title,
        required String date,
        required int amount,
        required bool isCredit,
      }) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: cs.surface,
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: theme.shadowColor.withOpacity(0.06),
            blurRadius: 12,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 20,
            backgroundColor:
            (isCredit ? Colors.green : Colors.red).withOpacity(0.1),
            child: Icon(
              isCredit
                  ? Icons.arrow_downward_rounded
                  : Icons.arrow_upward_rounded,
              color: isCredit ? Colors.green : Colors.red,
            ),
          ),
          const SizedBox(width: 14),

          /// Title + Date
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  date,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: cs.onSurface.withOpacity(0.6),
                  ),
                ),
              ],
            ),
          ),

          /// Amount
          Text(
            (isCredit ? "+ ₹" : "- ₹") + amount.toString(),
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.bold,
              color: isCredit ? Colors.green : Colors.red,
            ),
          ),
        ],
      ),
    );
  }
}
