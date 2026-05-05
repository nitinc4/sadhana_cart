/// Comprehensive Fix Script: Create All Missing Subcategories
///
/// This script:
/// 1. Finds all products with subcategories
/// 2. Identifies which subcategory documents are missing
/// 3. Creates all missing subcategory documents in batch
///
/// Usage:
///   dart fix_all_missing_subcategories.dart

import 'package:cloud_firestore/cloud_firestore.dart';

void main() async {
  final db = FirebaseFirestore.instance;

  print('═' * 60);
  print('FIX ALL MISSING SUBCATEGORIES (BATCH)');
  print('═' * 60);

  try {
    // Step 1: Load all existing subcategories
    print('\n📚 Step 1: Loading existing subcategory documents...\n');

    final subcatSnap = await db.collection('subcategory').get();
    final Set<String> existingKeys = {};

    for (final doc in subcatSnap.docs) {
      final data = doc.data();
      final category = data['category']?.toString() ?? '';
      final name = data['name']?.toString() ?? '';
      existingKeys.add('$category||$name');
    }

    print('✅ Loaded ${subcatSnap.docs.length} existing subcategories\n');

    // Step 2: Find all unique category+subcategory combinations in products
    print('Step 2: Scanning products for unique subcategories...\n');

    final productsSnap = await db.collection('products').get();
    final Set<String> productSubcategories = {};
    final Map<String, String> missingSubcategories = {};

    for (final doc in productsSnap.docs) {
      final data = doc.data();
      final category = data['category']?.toString() ?? '';
      final subcategory = data['subcategory']?.toString() ?? '';

      if (category.isEmpty || subcategory.isEmpty) continue;

      final key = '$category||$subcategory';
      productSubcategories.add(key);

      if (!existingKeys.contains(key)) {
        missingSubcategories[key] = subcategory;
      }
    }

    print('✅ Scanned ${productsSnap.docs.length} products');
    print('   Found ${productSubcategories.length} unique category+subcategory combinations');
    print('   ${missingSubcategories.length} are MISSING\n');

    // Step 3: Report what will be created
    if (missingSubcategories.isEmpty) {
      print('═' * 60);
      print('✅ GREAT NEWS! All subcategories exist!');
      print('═' * 60);
      return;
    }

    print('═' * 60);
    print('MISSING SUBCATEGORIES TO CREATE:');
    print('═' * 60 + '\n');

    int index = 1;
    for (final key in missingSubcategories.keys) {
      final parts = key.split('||');
      print('$index. Category: "${parts[0]}" → Subcategory: "${parts[1]}"');
      index++;
    }

    print('\n');

    // Step 4: Create all missing subcategories
    print('═' * 60);
    print('CREATING MISSING SUBCATEGORIES...');
    print('═' * 60 + '\n');

    int created = 0;
    final now = Timestamp.now();

    for (final key in missingSubcategories.keys) {
      final parts = key.split('||');
      final category = parts[0];
      final name = parts[1];

      try {
        final docRef = await db.collection('subcategory').add({
          'category': category,
          'name': name,
          'createdAt': now,
          'updatedAt': now,
        });

        print('✅ Created: "$name" in "$category"');
        print('   Document ID: ${docRef.id}\n');
        created++;
      } catch (e) {
        print('❌ Failed to create: "$name" in "$category"');
        print('   Error: $e\n');
      }
    }

    // Step 5: Summary
    print('═' * 60);
    print('CREATION COMPLETE');
    print('═' * 60);
    print('\n✅ Created $created subcategory documents');
    print('❌ Failed ${missingSubcategories.length - created} documents\n');

    if (created > 0) {
      print('🎉 Your products should now be visible under their subcategories!');
      print('\n📦 Products by missing subcategory:');

      for (final key in missingSubcategories.keys) {
        final parts = key.split('||');
        final category = parts[0];
        final subcategory = parts[1];

        final count = productsSnap.docs
            .where((doc) =>
                (doc.data()['category']?.toString() ?? '') == category &&
                (doc.data()['subcategory']?.toString() ?? '') == subcategory)
            .length;

        print('\n  "$subcategory" (in "$category"): $count products');
      }
    }

  } catch (e) {
    print('❌ Error: $e');
  }
}

