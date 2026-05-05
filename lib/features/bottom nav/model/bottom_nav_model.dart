import 'package:flutter/material.dart';
import 'package:sadhana_cart/features/cart/view/cart_page_mobile.dart';
import 'package:sadhana_cart/features/home%20screen/view/home_page_mobile.dart';
import 'package:sadhana_cart/features/profile/view/profile_page_mobile.dart';
import 'package:sadhana_cart/core/ui_template/catagories/categories_page_mobile.dart'; // ✅ New import

final List<Widget> bottomPages = [
  const HomePageMobile(),
  // ✅ Categories page with Violet background + your existing CategoriesListMobile
  const Scaffold(
    backgroundColor: Color(0xFFE1BEE7), // Violet background
    body: CategoriesPageMobile(), // ✅ Uses your existing widget
  ),
  const CartPageMobile(),
  const ProfilePageMobile(),
];
