import 'dart:developer';
import 'package:flutter_credit_card/flutter_credit_card.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sadhana_cart/core/enums/card_colors_enum.dart';
import 'package:sadhana_cart/core/enums/card_enums.dart';
import 'package:sadhana_cart/features/profile/widget/payment/model/wallet_model.dart';
import 'package:sadhana_cart/features/profile/widget/payment/model/wallet_state.dart';
import 'package:sadhana_cart/features/profile/widget/payment/service/wallet_service.dart';

/// ------------------------------
/// STATE PROVIDERS
/// ------------------------------

final walletStateProvider =
StateNotifierProvider<WalletNotifier, WalletState>(
      (ref) => WalletNotifier(),
);

final walletLoader = StateProvider<bool>((ref) => false);

/// Selected saved card (checkout)
final selectedWalletCardProvider = StateProvider<String?>((ref) => null);

/// ------------------------------
/// WALLET NOTIFIER
/// ------------------------------

class WalletNotifier extends StateNotifier<WalletState> {
  WalletNotifier() : super(WalletState.initial());

  /// 🔥 ALWAYS fetch from Firestore
  Future<void> fetchWallet() async {
    try {
      state = state.copyWith(isLoading: true, error: null);

      final cards = await WalletCardService.fetchWallet();

      state = state.copyWith(
        isLoading: false,
        wallet: cards,
      );
    } catch (e) {
      log("Wallet fetch error: $e");
      state = state.copyWith(
        isLoading: false,
        error: e.toString(),
      );
    }
  }

  /// ❌ NO local add
  /// ❌ NO balance logic
  /// ❌ NO sensitive updates

  /// Remove card locally after delete
  void removeCard(String cardId) {
    state = state.copyWith(
      wallet: state.wallet.where((e) => e.cardId != cardId).toList(),
    );
  }

  /// Find card by id (checkout)
  WalletModel? findByCardId(String? cardId) {
    if (cardId == null) return null;
    try {
      return state.wallet.firstWhere((e) => e.cardId == cardId);
    } catch (_) {
      return null;
    }
  }
}

/// ------------------------------
/// UI-ONLY PROVIDERS
/// (Add / Edit Card Screen)
/// ------------------------------

final creditCardTypeProvider =
StateProvider<CardType>((ref) => CardType.visa);

final creditCardImageProvider =
StateProvider<CardEnums>((ref) => CardEnums.visa);

final creditCardColorProvider =
StateProvider<CardColorsEnum>((ref) => CardColorsEnum.blue);
