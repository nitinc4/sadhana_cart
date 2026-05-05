import 'dart:developer';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:sadhana_cart/core/common model/category/category_model.dart';
import 'package:sadhana_cart/core/helper/hive_helper.dart';

class CategoryServices {
  static const String collectionName = "category";

  static final CollectionReference categoryRef =
  FirebaseFirestore.instance.collection(collectionName);

  static Future<List<CategoryModel>> getAllCategory() async {
    try {
      final QuerySnapshot querySnapshot = await categoryRef.get();

      final List<CategoryModel> data = querySnapshot.docs.map((doc) {
        final map = doc.data() as Map<String, dynamic>;

        return CategoryModel.fromMap({
          ...map,
          'id': doc.id, // ✅ always String
        });
      }).toList();

      // ✅ OPTIMIZED: Parallel Hive writes instead of sequential
      await Future.wait(
        data.map((category) => HiveHelper.addCategories(category: category)),
        eagerError: false,
      );

      return data;
    } catch (e, st) {
      log("Category service error: $e");
      log(st.toString());
      return [];
    }
  }
}
