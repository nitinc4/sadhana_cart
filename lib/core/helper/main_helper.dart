import 'dart:developer';

import 'package:firebase_core/firebase_core.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:sadhana_cart/firebase_options.dart';

// MODELS
import 'package:sadhana_cart/core/common model/banner/banner_model.dart';
import 'package:sadhana_cart/core/common model/brand/brand_model.dart';
import 'package:sadhana_cart/core/common model/category/category_model.dart';
import 'package:sadhana_cart/core/common model/favorite/favorite_model.dart';
import 'package:sadhana_cart/core/common model/notification/notification_model.dart';
import 'package:sadhana_cart/core/common model/search field/search_field_model.dart';
import 'package:sadhana_cart/core/common model/subcategory/subcategory_model.dart';

class MainHelper {
  // BOX NAMES
  static const String bannerBox = 'bannerBox';
  static const String categoryBox = 'categoryBox';
  static const String searchBox = 'searchBox';
  static const String subcategoryBox = 'subcategoryBox';
  static const String favoriteBox = 'favoriteBox';
  static const String brandBox = 'brandBox';
  static const String notificationBox = 'notificationBox';
  static const String localBox = 'localDataBox';

  static Future<void> inits() async {
    // 🔥 Firebase (INITIALIZE ONCE)
    try {
      await Firebase.initializeApp(
        options: DefaultFirebaseOptions.currentPlatform,
      );
    } catch (e, s) {
      log('Firebase init skipped / already initialized: $e');
      log('$s');
    }

    // 🔥 Hive (INITIALIZE ONCE)
    await Hive.initFlutter();

    // 🔐 REGISTER ADAPTERS SAFELY (ONCE ONLY)

    if (!Hive.isAdapterRegistered(1)) {
      Hive.registerAdapter(BannerModelAdapter());
    }

    if (!Hive.isAdapterRegistered(2)) {
      Hive.registerAdapter(CategoryModelAdapter());
    }

    if (!Hive.isAdapterRegistered(3)) {
      Hive.registerAdapter(SearchFieldModelAdapter());
    }

    if (!Hive.isAdapterRegistered(4)) {
      Hive.registerAdapter(SubcategoryModelAdapter());
    }

    if (!Hive.isAdapterRegistered(5)) {
      Hive.registerAdapter(FavoriteModelAdapter());
    }

    if (!Hive.isAdapterRegistered(6)) {
      Hive.registerAdapter(BrandModelAdapter());
    }

    // 🔔 NOTIFICATION MODEL (typeId = 8)
    if (!Hive.isAdapterRegistered(8)) {
      Hive.registerAdapter(NotificationModelAdapter());
    }

    // 📦 OPEN BOXES (SAFE TO CALL MULTIPLE TIMES)

    await Hive.openBox<BannerModel>(bannerBox);
    await Hive.openBox<CategoryModel>(categoryBox);
    await Hive.openBox<SearchFieldModel>(searchBox);
    await Hive.openBox<SubcategoryModel>(subcategoryBox);
    await Hive.openBox<FavoriteModel>(favoriteBox);
    await Hive.openBox<BrandModel>(brandBox);
    await Hive.openBox<NotificationModel>(notificationBox);
    await Hive.openBox(localBox);
  }
}
