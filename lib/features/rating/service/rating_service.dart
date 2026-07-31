import 'dart:developer';
import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:sadhana_cart/features/rating/model/rating_model.dart';

class RatingService {
  static final FirebaseFirestore _firestore =
      FirebaseFirestore.instance;

  static final FirebaseStorage _storage =
      FirebaseStorage.instance;

  static final CollectionReference _ratingRef =
  _firestore.collection('rating');

  static final CollectionReference _userRef =
  _firestore.collection('users');

  // ---------------- ADD ----------------
  static Future<bool> addRating({
    required String productId,
    required double rating,
    required String comment,
    List<File>? reviewImages,
  }) async {
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) return false;

      final userDoc = await _userRef.doc(user.uid).get();
      final userData =
      userDoc.data() as Map<String, dynamic>?;

      final userName = userData?['name'] ?? 'Anonymous';
      final profileImage = userData?['profileImage'] ?? '';

      final doc = _ratingRef.doc();

      List<String> imageUrls = [];

      if (reviewImages != null && reviewImages.isNotEmpty) {
        imageUrls =
        await _uploadImages(reviewImages, doc.id);
      }

      await doc.set(
        RatingModel(
          ratingId: doc.id,
          userId: user.uid,
          userName: userName,
          image: profileImage,
          productid: productId,
          rating: rating,
          comment: comment,
          reviewImages: imageUrls,
          createdAt: Timestamp.now(),
        ).toMap(),
      );

      return true;
    } catch (e) {
      log('addRating error: $e');
      return false;
    }
  }

  // ---------------- FETCH ----------------
  static Future<List<RatingModel>> fetchRating({
    required String productId,
  }) async {
    final snap1 = await _ratingRef.where('productId', isEqualTo: productId).get();
    final snap2 = await _ratingRef.where('productid', isEqualTo: productId).get();

    final allDocs = <String, QueryDocumentSnapshot>{};
    for (var doc in snap1.docs) allDocs[doc.id] = doc;
    for (var doc in snap2.docs) allDocs[doc.id] = doc;

    final docs = allDocs.values
        .map((e) =>
        RatingModel.fromMap(
            e.data() as Map<String, dynamic>))
        .toList();
    
    docs.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return docs;
  }

  // ---------------- AVERAGE ----------------
  static Future<double> getAverageRating({
    required String productId,
  }) async {
    final snap1 = await _ratingRef.where('productId', isEqualTo: productId).get();
    final snap2 = await _ratingRef.where('productid', isEqualTo: productId).get();

    final allDocs = <String, QueryDocumentSnapshot>{};
    for (var doc in snap1.docs) allDocs[doc.id] = doc;
    for (var doc in snap2.docs) allDocs[doc.id] = doc;

    if (allDocs.isEmpty) return 0;

    double total = 0;

    for (final doc in allDocs.values) {
      final data = doc.data() as Map<String, dynamic>;
      final ratingVal = data['rating'];
      if (ratingVal is num) {
        total += ratingVal.toDouble();
      } else if (ratingVal != null) {
        total += double.tryParse(ratingVal.toString()) ?? 0.0;
      }
    }

    return double.parse(
      (total / allDocs.length).toStringAsFixed(1),
    );
  }

  // ---------------- DELETE ----------------
  static Future<bool> deleteUserOwnRating({
    required String productId,
    required String ratingId,
  }) async {
    try {
      final doc = await _ratingRef.doc(ratingId).get();

      final data =
      doc.data() as Map<String, dynamic>?;

      final List<String> images =
      List<String>.from(data?['reviewImages'] ?? []);

      /// Delete images from storage
      for (final url in images) {
        try {
          await _storage.refFromURL(url).delete();
        } catch (_) {}
      }

      await _ratingRef.doc(ratingId).delete();

      return true;
    } catch (e) {
      log('deleteRating error: $e');
      return false;
    }
  }

  // ---------------- UPDATE ----------------
  static Future<bool> updateOwnRating({
    required String ratingId,
    required String productId,
    required double rating,
    required String comment,
    List<File>? newReviewImages,
    required List<String> remainingOldImages,
  }) async {
    try {
      final docSnapshot =
      await _ratingRef.doc(ratingId).get();

      final data =
      docSnapshot.data() as Map<String, dynamic>?;

      final List<String> existingImages =
      List<String>.from(data?['reviewImages'] ?? []);

      /// 🔥 Delete removed images from storage
      for (final oldUrl in existingImages) {
        if (!remainingOldImages.contains(oldUrl)) {
          try {
            await _storage.refFromURL(oldUrl).delete();
          } catch (_) {}
        }
      }

      /// Upload new images
      List<String> uploadedUrls = [];

      if (newReviewImages != null &&
          newReviewImages.isNotEmpty) {
        uploadedUrls =
        await _uploadImages(
            newReviewImages, ratingId);
      }

      /// Combine remaining old + new uploaded
      final List<String> finalImages = [
        ...remainingOldImages,
        ...uploadedUrls,
      ];

      /// Replace full image array
      await _ratingRef.doc(ratingId).update({
        'rating': rating,
        'comment': comment,
        'reviewImages': finalImages,
        'updatedAt': Timestamp.now(),
      });

      return true;
    } catch (e) {
      log('updateRating error: $e');
      return false;
    }
  }

  // ---------------- IMAGE UPLOAD ----------------
  static Future<List<String>> _uploadImages(
      List<File> images,
      String ratingId,
      ) async {
    final urls = <String>[];

    for (int i = 0; i < images.length; i++) {
      final fileName =
          "${DateTime.now().millisecondsSinceEpoch}_$i.jpg";

      final ref = _storage
          .ref()
          .child(
          'review_images/$ratingId/$fileName');

      await ref.putFile(images[i]);
      urls.add(await ref.getDownloadURL());
    }

    return urls;
  }
}
