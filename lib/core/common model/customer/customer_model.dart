// ignore_for_file: public_member_api_docs, sort_constructors_first
import 'dart:convert';

class CustomerModel {
  final String? customerId;
  final String? name;
  final String? email;

  // Backend field
  final int? contactNo;

  // UI friendly alias
  String? get phone => contactNo?.toString();

  final String? gender;
  final String? fcmToken;
  final String? profileImage;
  final String? referralCode;
  final String? referredBy;

  // Wallet fields: balance in rupees and wallet coins
  final int? walletBalance; // amount in INR (integer rupees)
  final int? walletCoins; // converted coins in-app

  // New field required by profile UI
  final DateTime? createdAt;

  CustomerModel({
    this.customerId,
    this.name,
    this.email,
    this.contactNo,
    this.gender,
    this.fcmToken,
    this.profileImage,
    this.referralCode,
    this.referredBy,
    this.walletBalance,
    this.walletCoins,
    this.createdAt,
  });

  // ------------------ MAP ------------------

  Map<String, dynamic> toMap() {
    return <String, dynamic>{
      'customerId': customerId,
      'name': name,
      'email': email,
      'contactNo': contactNo,
      'gender': gender,
      'fcmToken': fcmToken,
      'profileImage': profileImage,
      'referralCode': referralCode,
      'referredBy': referredBy,
      'walletBalance': walletBalance,
      'walletCoins': walletCoins,
      'createdAt': createdAt?.toIso8601String(),
    };
  }

  factory CustomerModel.fromMap(Map<String, dynamic> map) {
    return CustomerModel(
      customerId: map['customerId'],
      name: map['name'],
      email: map['email'],

      // handle int OR string from backend
      contactNo: map['contactNo'] != null
          ? int.tryParse(map['contactNo'].toString())
          : null,

      gender: map['gender'],
      fcmToken: map['fcmToken'],
      profileImage: map['profileImage'],
      referralCode: map['referralCode'],
      referredBy: map['referredBy'],

      // wallet fields
      walletBalance: map['walletBalance'] != null
          ? int.tryParse(map['walletBalance'].toString())
          : null,
      walletCoins: map['walletCoins'] != null
          ? int.tryParse(map['walletCoins'].toString())
          : null,

      createdAt: map['createdAt'] != null
          ? DateTime.tryParse(map['createdAt'].toString())
          : null,
    );
  }

  // ------------------ JSON ------------------

  String toJson() => json.encode(toMap());

  factory CustomerModel.fromJson(String source) =>
      CustomerModel.fromMap(json.decode(source));

  // ------------------ COPY ------------------

  CustomerModel copyWith({
    String? customerId,
    String? name,
    String? email,
    int? contactNo,
    String? gender,
    String? fcmToken,
    String? profileImage,
    String? referralCode,
    String? referredBy,
    int? walletBalance,
    int? walletCoins,
    DateTime? createdAt,
  }) {
    return CustomerModel(
      customerId: customerId ?? this.customerId,
      name: name ?? this.name,
      email: email ?? this.email,
      contactNo: contactNo ?? this.contactNo,
      gender: gender ?? this.gender,
      fcmToken: fcmToken ?? this.fcmToken,
      profileImage: profileImage ?? this.profileImage,
      referralCode: referralCode ?? this.referralCode,
      referredBy: referredBy ?? this.referredBy,
      walletBalance: walletBalance ?? this.walletBalance,
      walletCoins: walletCoins ?? this.walletCoins,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  @override
  String toString() {
    return 'CustomerModel(customerId: $customerId, name: $name, email: $email, phone: $phone, gender: $gender, walletBalance: $walletBalance, walletCoins: $walletCoins, createdAt: $createdAt)';
  }
}
