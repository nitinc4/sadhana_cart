// ignore_for_file: public_member_api_docs, sort_constructors_first
import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:hive/hive.dart';

part 'subcategory_model.g.dart';

@HiveType(typeId: 3)
class SubcategoryModel extends HiveObject {
  @HiveField(0)
  final String id;

  @HiveField(1)
  final String name;

  @HiveField(2)
  final String category;

  @HiveField(3)
  final DateTime? createdAt;

  @HiveField(4)
  final DateTime? updatedAt;

  @HiveField(5)
  final String? image;

  SubcategoryModel({
    required this.id,
    required this.name,
    required this.category,
    this.createdAt,
    this.updatedAt,
    this.image = '',
  });

  Map<String, dynamic> toMap() {
    return <String, dynamic>{
      'id': id,
      'name': name,
      'category': category,
      'createdAt': createdAt,
      'updatedAt': updatedAt,
      'image': image,
    };
  }

  /// ✅ SAFE Firestore parsing
  factory SubcategoryModel.fromMap(Map<String, dynamic> map) {
    return SubcategoryModel(
      id: map['id']?.toString() ?? '',
      name: map['name']?.toString() ?? '',

      /// 🔥 THIS IS THE FIX
      category: map['category'] is Map
          ? map['category']['category']?.toString() ?? ''
          : map['category']?.toString() ?? '',

      createdAt: map['createdAt'] is Timestamp
          ? (map['createdAt'] as Timestamp).toDate()
          : null,

      updatedAt: map['updatedAt'] is Timestamp
          ? (map['updatedAt'] as Timestamp).toDate()
          : null,
      image: map['image']?.toString(),
    );
  }

  String toJson() => json.encode(toMap());

  factory SubcategoryModel.fromJson(String source) =>
      SubcategoryModel.fromMap(json.decode(source) as Map<String, dynamic>);
}
