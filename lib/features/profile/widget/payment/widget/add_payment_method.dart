import 'package:flutter/material.dart';
import 'package:flutter_credit_card/flutter_credit_card.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sadhana_cart/core/enums/card_colors_enum.dart';
import 'package:sadhana_cart/core/enums/card_enums.dart' hide mapCardEnumToCardType;
import 'package:sadhana_cart/core/helper/navigation_helper.dart';
import 'package:sadhana_cart/core/widgets/custom_elevated_button.dart';
import 'package:sadhana_cart/core/widgets/loader.dart';
import 'package:sadhana_cart/core/utils/card_detection_helper.dart';
import 'package:sadhana_cart/features/profile/widget/payment/service/wallet_service.dart';
import 'package:sadhana_cart/features/profile/widget/payment/view model/wallet_notifier.dart';

class AddPaymentMethod extends ConsumerStatefulWidget {
  const AddPaymentMethod({super.key});

  @override
  ConsumerState<AddPaymentMethod> createState() => _AddPaymentMethodState();
}

class _AddPaymentMethodState extends ConsumerState<AddPaymentMethod> {
  final GlobalKey<FormState> formKey = GlobalKey<FormState>();

  String cardNumber = '';
  String expiryDate = '';
  String cardHolderName = '';
  String cvvCode = '';

  void onCreditCardModelChange(CreditCardModel model) {
    final detectedEnum = detectCardEnum(model.cardNumber);

    ref.read(creditCardImageProvider.notifier).state = detectedEnum;
    ref.read(creditCardTypeProvider.notifier).state =
        mapCardEnumToCardType(detectedEnum);
    ref.read(creditCardColorProvider.notifier).state =
        mapCardEnumToColor(detectedEnum);

    setState(() {
      cardNumber = model.cardNumber;
      expiryDate = model.expiryDate;
      cardHolderName = model.cardHolderName;
      cvvCode = model.cvvCode;
    });
  }

  @override
  Widget build(BuildContext context) {
    final cardType = ref.watch(creditCardTypeProvider);
    final cardImage = ref.watch(creditCardImageProvider);
    final cardColor = ref.watch(creditCardColorProvider);
    final loader = ref.watch(walletLoader);

    return Scaffold(
      appBar: AppBar(title: const Text('Add Card'), centerTitle: true),

      bottomNavigationBar: Padding(
        padding: const EdgeInsets.all(20),
        child: CustomElevatedButton(
          onPressed: () {
            if (!loader) {
              _handleAddCard(context);
            }
          },
          child: loader ? const Loader() : const Text("Add Card"),
        ),
      ),

      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            CreditCardWidget(
              cardBgColor: cardColor.color,
              cardNumber: cardNumber,
              expiryDate: expiryDate,
              cardHolderName: cardHolderName,
              cvvCode: cvvCode,
              obscureCardNumber: true,
              obscureCardCvv: true,
              cardType: cardType,
              showBackView: false,
              onCreditCardWidgetChange: (_) {},
              customCardTypeIcons: [
                CustomCardTypeIcon(
                  cardType: cardType,
                  cardImage: Image.asset(cardImage.image, height: 48),
                ),
              ],
            ),

            const SizedBox(height: 20),

            CreditCardForm(
              formKey: formKey,
              cardNumber: cardNumber,
              expiryDate: expiryDate,
              cardHolderName: cardHolderName,
              cvvCode: cvvCode,
              isCardNumberVisible: true,
              isExpiryDateVisible: true,
              isHolderNameVisible: true,
              onCreditCardModelChange: onCreditCardModelChange,
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _handleAddCard(BuildContext context) async {
    if (!formKey.currentState!.validate()) return;

    final cleanCard = cardNumber.replaceAll(' ', '');
    if (!isValidCardNumber(cleanCard)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Invalid card number")),
      );
      return;
    }

    final success = await WalletCardService.addWallet(
      context: context,
      ref: ref,
      maskedNumber: cardNumber,
      expiryDate: expiryDate,
      cardHolderName: cardHolderName,
      cardBrand: ref.read(creditCardTypeProvider).name,
      color: ref.read(creditCardColorProvider).label,
      last4Digits: cleanCard.substring(cleanCard.length - 4),
      tokenId: "TEMP_TOKEN",
    );

    if (success && context.mounted) {
      navigateBack(context: context);
    }
  }
}
