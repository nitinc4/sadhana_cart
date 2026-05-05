import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:sadhana_cart/core/helper/numeric_parser.dart';

class AddressModel {
  final String? id;
  final String? name;
  final String streetName;
  final String city;
  final String state;
  final int pinCode;
  final double lattitude;
  final double longitude;
  final int? phoneNumber;
  final Timestamp? timestamp;
  final String? title;
  final int? icon;
  AddressModel({
    this.id,
    this.name,
    required this.streetName,
    required this.city,
    required this.state,
    required this.pinCode,
    required this.lattitude,
    required this.longitude,
    this.phoneNumber,
    this.timestamp,
    this.title,
    this.icon,
  });

  Map<String, dynamic> toMap() {
    return <String, dynamic>{
      'id': id,
      'name': name,
      'streetName': streetName,
      'city': city,
      'state': state,
      'pinCode': pinCode,
      'lattitude': lattitude,
      'longitude': longitude,
      'phoneNumber': phoneNumber,
      'timestamp': timestamp,
      'title': title,
      'icon': icon,
    };
  }

  factory AddressModel.fromMap(Map<String, dynamic> map) {
    return AddressModel(
      id: map['id']?.toString(),
      name: map['name']?.toString(),
      streetName: map['streetName']?.toString() ?? '',
      city: map['city']?.toString() ?? '',
      state: map['state']?.toString() ?? '',
      pinCode: NumericParser.parseInt(map['pinCode']),
      lattitude: NumericParser.parseDouble(map['lattitude']),
      longitude: NumericParser.parseDouble(map['longitude']),
      phoneNumber: NumericParser.parseInt(map['phoneNumber']),
      timestamp: map['timestamp'] is Timestamp ? map['timestamp'] as Timestamp : null,
      title: map['title']?.toString(),
      icon: NumericParser.parseInt(map['icon']),
    );
  }

  String toJson() => json.encode(toMap());

  factory AddressModel.fromJson(String source) =>
      AddressModel.fromMap(json.decode(source) as Map<String, dynamic>);

  @override
  String toString() {
    return 'AddressModel(id: $id, name: $name, streetName: $streetName, city: $city, state: $state, pinCode: $pinCode, lattitude: $lattitude, longitude: $longitude, phoneNumber: $phoneNumber, timestamp: $timestamp, title: $title, icon: $icon)';
  }
}
