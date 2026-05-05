import 'dart:convert';
import 'package:hive/hive.dart';

class WalletModel extends HiveObject {
  final String cardId;
  final String customerId;
  final String maskedNumber;
  final String expiryDate;
  final String cardHolderName;
  final String cardBrand;
  final String color;
  final String last4Digits;

  /// 🔐 Gateway token (NOT CVV)
  final String tokenId;

  WalletModel({
    required this.cardId,
    required this.customerId,
    required this.maskedNumber,
    required this.expiryDate,
    required this.cardHolderName,
    required this.cardBrand,
    required this.color,
    required this.last4Digits,
    required this.tokenId,
  });

  /// ----------------------------
  /// FIRESTORE MAP
  /// ----------------------------
  Map<String, dynamic> toMap() {
    return {
      'cardId': cardId,
      'customerId': customerId,
      'maskedNumber': maskedNumber,
      'expiryDate': expiryDate,
      'cardHolderName': cardHolderName,
      'cardBrand': cardBrand,
      'color': color,
      'last4Digits': last4Digits,
      'tokenId': tokenId,
    };
  }

  factory WalletModel.fromMap(Map<String, dynamic> map) {
    return WalletModel(
      cardId: map['cardId'] ?? '',
      customerId: map['customerId'] ?? '',
      maskedNumber: map['maskedNumber'] ?? '',
      expiryDate: map['expiryDate'] ?? '',
      cardHolderName: map['cardHolderName'] ?? '',
      cardBrand: map['cardBrand'] ?? '',
      color: map['color'] ?? '',
      last4Digits: map['last4Digits'] ?? '',
      tokenId: map['tokenId'] ?? '',
    );
  }

  /// ----------------------------
  /// UI HELPERS
  /// ----------------------------
  String get cardBrandIcon {
    switch (cardBrand.toLowerCase()) {
      case 'visa':
        return 'assets/cards/visa.png';
      case 'mastercard':
        return 'assets/cards/mastercard.png';
      case 'rupay':
        return 'assets/cards/rupay.png';
      case 'discover':
        return 'assets/cards/discover.png';
      default:
        return 'assets/cards/card.png';
    }
  }

  /// ----------------------------
  /// JSON
  /// ----------------------------
  String toJson() => json.encode(toMap());

  factory WalletModel.fromJson(String source) =>
      WalletModel.fromMap(json.decode(source));

  /// ----------------------------
  /// COPY
  /// ----------------------------
  WalletModel copyWith({
    String? cardHolderName,
  }) {
    return WalletModel(
      cardId: cardId,
      customerId: customerId,
      maskedNumber: maskedNumber,
      expiryDate: expiryDate,
      cardHolderName: cardHolderName ?? this.cardHolderName,
      cardBrand: cardBrand,
      color: color,
      last4Digits: last4Digits,
      tokenId: tokenId,
    );
  }
}
