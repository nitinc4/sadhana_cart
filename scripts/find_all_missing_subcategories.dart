/// Diagnostic Script: Find All Missing Subcategories
///
/// This script identifies all products whose subcategory doesn't exist
/// as a document in the subcategory collection.
///
/// Usage:
///   dart find_all_missing_subcategories.dart

import 'package:cloud_firestore/cloud_firestore.dart';

void main() async {
  final db = FirebaseFirestore.instance;

  print('═' * 60);
  print('FIND ALL MISSING SUBCATEGORIES');
  print('═' * 60);

  try {
    // Step 1: Load all subcategories
    print('\n📚 Step 1: Loading all subcategory documents...\n');

    final subcatSnap = await db.collection('subcategory').get();
    final Map<String, Set<String>> existingSubcats = {};

    for (final doc in subcatSnap.docs) {
      final data = doc.data();
      final category = data['category']?.toString() ?? '';
      final name = data['name']?.toString() ?? '';

      if (!existingSubcats.containsKey(category)) {
        existingSubcats[category] = {};
      }
      existingSubcats[category]!.add(name);
    }

    print('Loaded ${subcatSnap.docs.length} subcategory documents');
    print('Categories found: ${existingSubcats.keys.toList().join(", ")}\n');

    // Step 2: Check all products
    print('Step 2: Scanning all products for missing subcategories...\n');

    final productsSnap = await db.collection('products').get();
    final Map<String, List<String>> missingSubcats = {};
    final List<String> productsWithMissing = [];

    print('Checking ${productsSnap.docs.length} products...\n');

    for (final doc in productsSnap.docs) {
      final data = doc.data();
      final productName = data['name']?.toString() ?? 'UNKNOWN';
      final productId = doc.id;
      final category = data['category']?.toString() ?? '';
      final subcategory = data['subcategory']?.toString() ?? '';

      if (subcategory.isEmpty) {
        continue; // Skip products with no subcategory
      }

      final existingInCategory =
          existingSubcats[category] ?? {};

      if (!existingInCategory.contains(subcategory)) {
        // This is a missing subcategory
        final key = '$category → $subcategory';
        if (!missingSubcats.containsKey(key)) {
          missingSubcats[key] = [];
        }
        missingSubcats[key]!.add(productName);
        productsWithMissing.add('$productName (ID: $productId)');
      }
    }

    // Step 3: Report findings
    print('═' * 60);
    print('FINDINGS:');
    print('═' * 60);

    if (missingSubcats.isEmpty) {
      print('\n✅ GOOD NEWS! All products have matching subcategory documents!');
    } else {
      print('\n❌ FOUND ${missingSubcats.length} MISSING SUBCATEGORY DOCUMENTS:\n');

      missingSubcats.forEach((key, products) {
        print('Missing: $key');
        print('Products affected: ${products.length}');
        for (final product in products.take(5)) {
          print('  - $product');
        }
        if (products.length > 5) {
          print('  ... and ${products.length - 5} more');
        }
        print('');
      });

      print('═' * 60);
      print('AFFECTED PRODUCTS (${productsWithMissing.length}):');
      print('═' * 60);
      for (final product in productsWithMissing) {
        print('  • $product');
      }
    }

    print('\n' + '═' * 60);
    print('DIAGNOSTIC COMPLETE');
    print('═' * 60);

    if (missingSubcats.isNotEmpty) {
      print('\n📝 TO FIX: Create these missing subcategory documents:');
      print('');

      int index = 1;
      missingSubcats.forEach((key, _) {
        final parts = key.split(' → ');
        print('$index. Create in subcategory collection:');
        print('   {');
        print('     "category": "${parts[0]}",');
        print('     "name": "${parts[1]}"');
        print('   }');
        print('');
        index++;
      });
    }
  } catch (e) {
    print('❌ Error: $e');
  }
}

