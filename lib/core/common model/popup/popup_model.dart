import 'package:cloud_firestore/cloud_firestore.dart';

class PopupModel {
  final String id;
  final String buttonLink;
  final String buttonText;
  final String description;
  final String frequency;
  final String imageUrl;
  final bool isActive;
  final String title;
  final DateTime? startDate;
  final DateTime? endDate;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  PopupModel({
    required this.id,
    required this.buttonLink,
    required this.buttonText,
    required this.description,
    required this.frequency,
    required this.imageUrl,
    required this.isActive,
    required this.title,
    this.startDate,
    this.endDate,
    this.createdAt,
    this.updatedAt,
  });

  factory PopupModel.fromMap(Map<String, dynamic> map, String id) {
    return PopupModel(
      id: id,
      buttonLink: map['buttonLink'] as String? ?? '',
      buttonText: map['buttonText'] as String? ?? '',
      description: map['description'] as String? ?? '',
      frequency: map['frequency'] as String? ?? 'session',
      imageUrl: map['imageUrl'] as String? ?? '',
      isActive: map['isActive'] as bool? ?? false,
      title: map['title'] as String? ?? '',
      startDate: (map['startDate'] as Timestamp?)?.toDate(),
      endDate: (map['endDate'] as Timestamp?)?.toDate(),
      createdAt: (map['createdAt'] as Timestamp?)?.toDate(),
      updatedAt: (map['updatedAt'] as Timestamp?)?.toDate(),
    );
  }

  factory PopupModel.fromDocument(DocumentSnapshot doc) {
    return PopupModel.fromMap(doc.data() as Map<String, dynamic>, doc.id);
  }

  Map<String, dynamic> toMap() {
    return {
      'buttonLink': buttonLink,
      'buttonText': buttonText,
      'description': description,
      'frequency': frequency,
      'imageUrl': imageUrl,
      'isActive': isActive,
      'title': title,
      if (startDate != null) 'startDate': Timestamp.fromDate(startDate!),
      if (endDate != null) 'endDate': Timestamp.fromDate(endDate!),
      if (createdAt != null) 'createdAt': Timestamp.fromDate(createdAt!),
      if (updatedAt != null) 'updatedAt': Timestamp.fromDate(updatedAt!),
    };
  }
}
