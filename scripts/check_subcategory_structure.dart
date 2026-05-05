/// Diagnostic Script: Check subcategory structure
///
/// This script helps diagnose why products aren't showing under subcategories.
/// Run this to see:
/// 1. All subcategories and their category field values
/// 2. How products are storing subcategory data
/// 3. Mismatches between product subcategory and subcategory docs
///
/// Usage:
///   dart check_subcategory_structure.dart

import 'package:cloud_firestore/cloud_firestore.dart';

void main() async {
  final db = FirebaseFirestore.instance;

  print('═' * 60);
  print('SUBCATEGORY STRUCTURE DIAGNOSTIC');
  print('═' * 60);

  try {
    // Step 1: List all subcategories
    print('\n📚 STEP 1: Fetching all subcategories...\n');
    final subcatSnap = await db.collection('subcategory').get();

    print('Found ${subcatSnap.docs.length} subcategory documents:\n');

    for (final doc in subcatSnap.docs) {
      final data = doc.data();
      final name = data['name'] ?? 'NO NAME';
      final category = data['category'] ?? 'NO CATEGORY FIELD';

      print('✓ Subcategory Document:');
      print('  ID: ${doc.id}');
      print('  Name: "$name"');
      print('  Category: "$category"');
      print('  Full data: $data');
      print('');
    }

    // Step 2: Check products and their subcategory values
    print('\n' + '═' * 60);
    print('📦 STEP 2: Checking products and subcategory values...\n');

    final productsSnap = await db.collection('products').limit(20).get();
    print('Sampled ${productsSnap.docs.length} products:\n');

    for (final doc in productsSnap.docs) {
      final data = doc.data();
      final name = data['name'] ?? 'NO NAME';
      final category = data['category'] ?? 'NO CATEGORY';
      final subcategory = data['subcategory'];

      print('Product: "$name"');
      print('  Category: "$category"');
      print('  Subcategory field: $subcategory (type: ${subcategory?.runtimeType})');

      // Check if subcategory matches any subcategory doc name
      bool found = false;
      for (final subDoc in subcatSnap.docs) {
        final subData = subDoc.data();
        final subName = subData['name'];
        final subCategory = subData['category'];

        if (subName == subcategory && subCategory == category) {
          print('  ✅ MATCH FOUND: Matches subcategory doc "$subName" in "$subCategory"');
          found = true;
          break;
        }
      }

      if (!found && subcategory != null) {
        print('  ❌ NO MATCH: No subcategory doc with name="$subcategory" and category="$category"');
      }
      print('');
    }

    // Step 3: Check for "Footwears" / "Shoe" specifically
    print('\n' + '═' * 60);
    print('🔍 STEP 3: Checking for Footwears → Shoe specifically...\n');

    final footwearsSubcats = subcatSnap.docs.where((doc) {
      final data = doc.data();
      return data['category'] == 'Footwears';
    }).toList();

    print('Subcategories for "Footwears": ${footwearsSubcats.length}');
    for (final doc in footwearsSubcats) {
      final data = doc.data();
      print('  - ID: ${doc.id}, Name: "${data['name']}", Category: "${data['category']}"');
    }

    // Check for product with subcategory "Shoe"
    print('\nProducts with subcategory="Shoe":');
    final shoeProducts = productsSnap.docs.where((doc) {
      final data = doc.data();
      return data['subcategory'] == 'Shoe' && data['category'] == 'Footwears';
    }).toList();

    print('Found ${shoeProducts.length} products');
    for (final doc in shoeProducts) {
      final data = doc.data();
      print('  - "${data['name']}" (ID: ${doc.id})');
    }

    if (shoeProducts.isNotEmpty && footwearsSubcats.isEmpty) {
      print('\n⚠️  ISSUE FOUND:');
      print('   Products have subcategory="Shoe" and category="Footwears"');
      print('   BUT there is NO subcategory document with name="Shoe" and category="Footwears"');
      print('\n✅ FIX: Create a subcategory document with:');
      print('   {');
      print('     "name": "Shoe",');
      print('     "category": "Footwears"');
      print('   }');
    }

    if (footwearsSubcats.isNotEmpty && shoeProducts.isEmpty) {
      print('\n⚠️  ISSUE FOUND:');
      print('   Subcategory "Shoe" exists for "Footwears"');
      print('   BUT no products have subcategory="Shoe"');
      print('\n✅ FIX: Update products to have subcategory="Shoe"');
    }

  } catch (e) {
    print('❌ Error: $e');
  }

  print('\n' + '═' * 60);
  print('DIAGNOSTIC COMPLETE');
  print('═' * 60);
}

