import 'dart:developer';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:sadhana_cart/core/common model/subcategory/subcategory_model.dart';
import 'package:sadhana_cart/core/helper/hive_helper.dart';

class SubcategoryService {
  static const String subcategoryName = "subcategory";

  static final CollectionReference subcategoryRef =
  FirebaseFirestore.instance.collection(subcategoryName);

  /// 🔹 Get ALL subcategories
  static Future<List<SubcategoryModel>> fetchSubcategory() async {
    try {
      final QuerySnapshot querySnapshot = await subcategoryRef.get();

      final List<SubcategoryModel> data = querySnapshot.docs.map((doc) {
        try {
          final map = doc.data() as Map<String, dynamic>;
          return SubcategoryModel.fromMap({
            ...map,
            'id': doc.id,
          });
        } catch (e) {
          return null;
        }
      }).whereType<SubcategoryModel>().toList();

      for (final element in data) {
        await HiveHelper.addSubcategory(subcategory: element);
      }

      return data;
    } catch (e) {
      return [];
    }
  }

  /// 🔥 FIXED: Get subcategories by category name
  static Future<List<SubcategoryModel>> fetchSubcategoryByCategoryName({
    required String category,
  }) async {
    try {
      log('SubcategoryService: Fetching subcategories for category="$category"');

      // Use simple 'category' field on subcategory documents; this expects
      // subcategory docs to save the parent category as a string under 'category'.
      final QuerySnapshot querySnapshot = await subcategoryRef
          .where('category', isEqualTo: category)
          .get();

      log('SubcategoryService: Found ${querySnapshot.docs.length} subcategories for category="$category"');

      final List<SubcategoryModel> data = querySnapshot.docs.map((doc) {
        final map = doc.data() as Map<String, dynamic>;
        final subcat = SubcategoryModel.fromMap({
          ...map,
          'id': doc.id,
        });
        log('  - Subcategory: id=${subcat.id}, name="${subcat.name}", category="${subcat.category}"');
        return subcat;
      }).toList();

      return data;
    } catch (e) {
      log("❌ subcategory by category error: $e");
      return [];
    }
  }
}
