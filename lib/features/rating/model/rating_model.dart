// ignore_for_file: public_member_api_docs, sort_constructors_first
import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';

class RatingModel {
  final String ratingId;
  final String userId;
  final String userName;
  final String productid;
  final String image;
  final double rating;
  final String comment;
  final List<String> reviewImages; // New field for review images
  final Timestamp createdAt;
  RatingModel({
    required this.ratingId,
    required this.userId,
    required this.userName,
    required this.productid,
    required this.image,
    required this.rating,
    required this.comment,
    required this.reviewImages, // New field
    required this.createdAt,
  });

  Map<String, dynamic> toMap() {
    return <String, dynamic>{
      'ratingId': ratingId,
      'userId': userId,
      'userName': userName,
      'productId': productid, // Changed from productid to productId for website compatibility
      'image': image,
      'rating': rating,
      'comment': comment,
      'images': reviewImages, // Changed from reviewImages to images for website compatibility
      'createdAt': createdAt,
    };
  }

  factory RatingModel.fromMap(Map<String, dynamic> map) {
    // Defensive parsing: avoid `as String` on possibly null fields.
    String _asString(dynamic v, [String fallback = '']) {
      try {
        if (v == null) return fallback;
        return v.toString();
      } catch (_) {
        return fallback;
      }
    }

    double _asDouble(dynamic v, [double fallback = 0.0]) {
      if (v == null) return fallback;
      if (v is double) return v;
      if (v is int) return v.toDouble();
      return double.tryParse(v.toString()) ?? fallback;
    }

    Timestamp _asTimestamp(dynamic v) {
      if (v is Timestamp) return v;
      if (v is int) return Timestamp.fromMillisecondsSinceEpoch(v);
      try {
        return Timestamp.fromDate(DateTime.parse(v.toString()));
      } catch (_) {
        return Timestamp.now();
      }
    }

    return RatingModel(
      ratingId: _asString(map['ratingId'], ''),
      userId: _asString(map['userId'], ''),
      userName: _asString(map['userName'], 'Anonymous'),
      productid: _asString(map['productId'] ?? map['productid'], ''),
      image: _asString(map['image'], ''),
      rating: _asDouble(map['rating'], 0.0),
      comment: _asString(map['comment'], ''),
      reviewImages: ((map['images'] ?? map['reviewImages']) is List)
          ? ((map['images'] ?? map['reviewImages']) as List).map((e) => _asString(e)).where((s) => s.isNotEmpty).toList()
          : <String>[],
      createdAt: _asTimestamp(map['createdAt'] ?? Timestamp.now()),
    );
  }

  String toJson() => json.encode(toMap());

  factory RatingModel.fromJson(String source) =>
      RatingModel.fromMap(json.decode(source) as Map<String, dynamic>);
}
