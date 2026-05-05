/// Fix Script: Create missing "Shoe" subcategory for "Footwears"
///
/// This script creates the missing subcategory document for:
/// - name: "Shoe"
/// - category: "Footwears"
///
/// Your products have subcategory="Shoe" and category="Footwears",
/// but this subcategory document doesn't exist in Firestore.
///
/// Usage:
///   dart create_missing_shoe_subcategory.dart

import 'package:cloud_firestore/cloud_firestore.dart';

void main() async {
  final db = FirebaseFirestore.instance;
  final subcategoryRef = db.collection('subcategory');

  print('═' * 60);
  print('CREATE MISSING SHOE SUBCATEGORY');
  print('═' * 60);

  try {
    // Step 1: Check if "Shoe" subcategory already exists
    print('\n🔍 Step 1: Checking if "Shoe" subcategory exists...\n');

    final existingSnap = await subcategoryRef
        .where('category', isEqualTo: 'Footwears')
        .where('name', isEqualTo: 'Shoe')
        .get();

    if (existingSnap.docs.isNotEmpty) {
      print('✅ "Shoe" subcategory already exists!');
      print('ID: ${existingSnap.docs.first.id}');
      print('Data: ${existingSnap.docs.first.data()}');
      print('\nNo action needed.');
      return;
    }

    // Step 2: List all existing subcategories for Footwears
    print('\n📚 Step 2: Existing subcategories for "Footwears":\n');

    final footwearsSnap = await subcategoryRef
        .where('category', isEqualTo: 'Footwears')
        .get();

    if (footwearsSnap.docs.isEmpty) {
      print('No subcategories found for Footwears');
    } else {
      for (final doc in footwearsSnap.docs) {
        final data = doc.data();
        print('  - ID: ${doc.id}');
        print('    Name: "${data['name']}"');
        print('    Category: "${data['category']}"');
      }
    }

    // Step 3: Create the missing "Shoe" subcategory
    print('\n➕ Step 3: Creating "Shoe" subcategory for "Footwears"...\n');

    final now = Timestamp.now();
    final docRef = await subcategoryRef.add({
      'name': 'Shoe',
      'category': 'Footwears',
      'createdAt': now,
      'updatedAt': now,
    });

    print('✅ Successfully created!');
    print('Document ID: ${docRef.id}');
    print('\nDocument data:');
    print('  name: "Shoe"');
    print('  category: "Footwears"');
    print('  createdAt: $now');
    print('  updatedAt: $now');

    // Step 4: Verify it was created
    print('\n📦 Step 4: Verifying creation...\n');

    final verifySnap = await subcategoryRef.doc(docRef.id).get();
    if (verifySnap.exists) {
      print('✅ Verification successful!');
      print('Data: ${verifySnap.data()}');

      // Count products that should now be visible
      print('\n🔗 Step 5: Checking products with subcategory="Shoe"...\n');

      final productsSnap = await db.collection('products')
          .where('subcategory', isEqualTo: 'Shoe')
          .where('category', isEqualTo: 'Footwears')
          .get();

      print('Found ${productsSnap.docs.length} products with subcategory="Shoe":');
      for (final doc in productsSnap.docs) {
        final data = doc.data();
        print('  - "${data['name']}" (ID: ${doc.id})');
      }

      print('\n' + '═' * 60);
      print('✅ FIX COMPLETE');
      print('═' * 60);
      print('\nYour products should now appear under the Shoe subcategory!');
    } else {
      print('❌ Verification failed - document not found!');
    }
  } catch (e) {
    print('❌ Error: $e');
  }
}

