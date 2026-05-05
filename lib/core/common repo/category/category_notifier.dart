import 'dart:developer';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sadhana_cart/core/common model/category/category_model.dart';
import 'package:sadhana_cart/core/common services/category/category_services.dart';

final categoryAsyncProvider =
FutureProvider<List<CategoryModel>>((ref) async {
  try {
    log("Fetching categories...");
    final categories = await CategoryServices.getAllCategory();
    log("Fetched ${categories.length} categories");
    return categories;
  } catch (e, st) {
    log("Category async error: $e");
    log(st.toString());
    return [];
  }
});
