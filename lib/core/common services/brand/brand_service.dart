import 'dart:developer';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:sadhana_cart/core/common%20model/brand/brand_model.dart';
import 'package:sadhana_cart/core/helper/hive_helper.dart';

class BrandService {
  static const String brand = "brands";

  static final CollectionReference brandRef = FirebaseFirestore.instance
      .collection(brand);

  static Future<List<BrandModel>> fetchBrands() async {
    try {
      final QuerySnapshot querySnapshot = await brandRef.get();
      final data = querySnapshot.docs.map((e) {
        final map = Map<String, dynamic>.from(e.data() as Map<String, dynamic>);
        map['id'] = e.id;
        return BrandModel.fromMap(map);
      }).toList();

      // Store in local storage safely
      try {
        for (final brand in data) {
          await HiveHelper.addBrand(brand: brand);
        }
      } catch (hiveErr) {
        log("brand service hive error: $hiveErr");
      }
      
      return data;
    } catch (e) {
      log("brand service error: $e");
      return [];
    }
  }
}
