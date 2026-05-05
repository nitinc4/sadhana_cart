import 'package:carousel_slider/carousel_slider.dart';
import 'package:flutter/material.dart';
import 'package:flutter_credit_card/flutter_credit_card.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sadhana_cart/core/enums/card_colors_enum.dart';
import 'package:sadhana_cart/core/helper/string_helper.dart';
import 'package:sadhana_cart/features/profile/widget/payment/view model/wallet_loading_page.dart';
import 'package:sadhana_cart/features/profile/widget/payment/view model/wallet_notifier.dart';

class ListWalletPage extends ConsumerStatefulWidget {
  const ListWalletPage({super.key});

  @override
  ConsumerState<ListWalletPage> createState() => _ListWalletPageState();
}

class _ListWalletPageState extends ConsumerState<ListWalletPage> {
  int _currentIndex = 0;

  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      ref.read(walletStateProvider.notifier).fetchWallet();
    });
  }

  @override
  Widget build(BuildContext context) {
    final walletData = ref.watch(walletStateProvider);
    final size = MediaQuery.of(context).size;

    if (walletData.isLoading) {
      return const WalletLoadingPage();
    }

    if (walletData.wallet.isEmpty) {
      return const Center(child: Text("No Cards Added"));
    }

    return Column(
      children: [
        CarouselSlider(
          items: walletData.wallet.map((wallet) {
            final cardType = CardType.values.firstWhere(
                  (c) => c.name == wallet.cardBrand,
              orElse: () => CardType.otherBrand,
            );

            final cardColor = CardColorsEnum.values.firstWhere(
                  (e) => e.label == wallet.color,
              orElse: () => CardColorsEnum.blue,
            );

            final cardImage =
            StringHelper.getImageByCardBrand(card: cardType);

            return CreditCardWidget(
              cardBgColor: cardColor.color,
              enableFloatingCard: false,
              bankName: '',
              cardNumber: wallet.maskedNumber,
              obscureCardNumber: false,
              expiryDate: wallet.expiryDate,
              cardHolderName: wallet.cardHolderName,
              isHolderNameVisible: true,

              /// 🔐 NEVER show CVV for saved cards
              cvvCode: '',
              obscureCardCvv: true,
              showBackView: false,
              cardType: cardType,

              onCreditCardWidgetChange: (_) {},
              customCardTypeIcons: [
                CustomCardTypeIcon(
                  cardType: cardType,
                  cardImage:
                  Image.asset(cardImage, height: 48, width: 48),
                ),
              ],
            );
          }).toList(),
          options: CarouselOptions(
            height: size.height * 0.3,
            enlargeCenterPage: true,
            viewportFraction: 1,
            enableInfiniteScroll: false,
            onPageChanged: (index, reason) {
              setState(() => _currentIndex = index);
            },
          ),
        ),

        const SizedBox(height: 10),

        /// DOT INDICATOR
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: walletData.wallet.asMap().entries.map((entry) {
            return Container(
              width: 8,
              height: 8,
              margin: const EdgeInsets.symmetric(horizontal: 4),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: _currentIndex == entry.key
                    ? Colors.black
                    : Colors.grey.shade400,
              ),
            );
          }).toList(),
        ),
      ],
    );
  }
}
