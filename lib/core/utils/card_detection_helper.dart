import 'package:flutter_credit_card/flutter_credit_card.dart';
import 'package:sadhana_cart/core/enums/card_colors_enum.dart';
import 'package:sadhana_cart/core/enums/card_enums.dart';

/// ------------------------------------------------
/// CARD BRAND DETECTION (BIN BASED)
/// ------------------------------------------------

CardEnums detectCardEnum(String cardNumber) {
  final input = cardNumber.replaceAll(' ', '');

  if (input.isEmpty) return CardEnums.unknown;

  /// VISA
  if (input.startsWith('4')) {
    return CardEnums.visa;
  }

  /// MASTERCARD (51–55, 2221–2720)
  if (RegExp(r'^(5[1-5]|22[2-9]|2[3-6]|27[01]|2720)').hasMatch(input)) {
    return CardEnums.masterCard;
  }

  /// RUPAY (India)
  if (input.startsWith('60') ||
      input.startsWith('65') ||
      input.startsWith('81') ||
      input.startsWith('82')) {
    return CardEnums.rupay;
  }

  /// DISCOVER
  if (input.startsWith('6011') ||
      input.startsWith('65') ||
      RegExp(r'^64[4-9]').hasMatch(input)) {
    return CardEnums.discover;
  }

  return CardEnums.unknown;
}

/// ------------------------------------------------
/// MAP TO flutter_credit_card CardType
/// ------------------------------------------------

CardType mapCardEnumToCardType(CardEnums value) {
  switch (value) {
    case CardEnums.visa:
      return CardType.visa;
    case CardEnums.masterCard:
      return CardType.mastercard;
    case CardEnums.discover:
      return CardType.discover;
    case CardEnums.rupay:
      return CardType.otherBrand; // flutter_credit_card limitation
    default:
      return CardType.otherBrand;
  }
}

/// ------------------------------------------------
/// AUTO ASSIGN CARD COLOR (UI ONLY)
/// ------------------------------------------------

CardColorsEnum mapCardEnumToColor(CardEnums value) {
  switch (value) {
    case CardEnums.visa:
      return CardColorsEnum.blue;
    case CardEnums.masterCard:
      return CardColorsEnum.red;
    case CardEnums.rupay:
      return CardColorsEnum.green;
    case CardEnums.discover:
      return CardColorsEnum.purple;
    default:
      return CardColorsEnum.grey;
  }
}

/// ------------------------------------------------
/// LUHN ALGORITHM (CARD VALIDATION)
/// ------------------------------------------------

bool isValidCardNumber(String cardNumber) {
  final input = cardNumber.replaceAll(' ', '');

  if (input.length < 12) return false;

  int sum = 0;
  bool alternate = false;

  for (int i = input.length - 1; i >= 0; i--) {
    int n = int.tryParse(input[i]) ?? 0;

    if (alternate) {
      n *= 2;
      if (n > 9) n -= 9;
    }

    sum += n;
    alternate = !alternate;
  }

  return sum % 10 == 0;
}

/// ------------------------------------------------
/// CVV VALIDATION (BASED ON CARD TYPE)
/// ------------------------------------------------

bool isValidCvv(String cvv, CardEnums cardEnum) {
  if (cardEnum == CardEnums.unknown) return false;

  /// AMEX support if added later
  // if (cardEnum == CardEnums.amex) return cvv.length == 4;

  return cvv.length == 3;
}

/// ------------------------------------------------
/// EXPIRY DATE VALIDATION (MM/YY)
/// ------------------------------------------------

bool isValidExpiry(String expiry) {
  if (!expiry.contains('/')) return false;

  final parts = expiry.split('/');
  if (parts.length != 2) return false;

  final month = int.tryParse(parts[0]) ?? 0;
  final year = int.tryParse(parts[1]) ?? 0;

  if (month < 1 || month > 12) return false;

  final now = DateTime.now();
  final expiryDate = DateTime(2000 + year, month + 1, 0);

  return expiryDate.isAfter(now);
}
