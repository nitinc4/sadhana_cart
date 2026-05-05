library;

import 'package:cloud_firestore/cloud_firestore.dart';

void main() async {

  final db = FirebaseFirestore.instance;
  final subcatsRef = db.collection('subcategory');
  final productsRef = db.collection('products');

  try {
    final subcatSnapshot = await subcatsRef.get();
    final nameToIdMap = <String, String>{};
    for (final doc in subcatSnapshot.docs) {
      final data = doc.data();
      final name = data['name']?.toString().toLowerCase().trim() ?? '';
      if (name.isNotEmpty) {
        nameToIdMap[name] = doc.id;
      }
    }
    final productsSnapshot = await productsRef.get();
    int updated = 0;
    int skipped = 0;
    final batch = FirebaseFirestore.instance.batch();
    int batchCount = 0;
    const batchSize = 500;

    for (final productDoc in productsSnapshot.docs) {
      try {
        final productData = productDoc.data();

        // Skip if already has subcategoryId
        if (productData['subcategoryId'] != null) {
          skipped++;
          continue;
        }

        // Extract subcategory from product
        String? productSubcategory;
        final subField = productData['subcategory'];

        if (subField is String) {
          productSubcategory = subField.toLowerCase().trim();
        } else if (subField is Map) {
          // If it's a nested map, try to extract name or id
          productSubcategory = (subField['name'] ?? subField['id'])?.toString().toLowerCase().trim();
        }

        // Find matching subcategory id
        if (productSubcategory != null && productSubcategory.isNotEmpty) {
          final matchedId = nameToIdMap[productSubcategory];
          if (matchedId != null) {
            batch.update(productDoc.reference, {'subcategoryId': matchedId});
            updated++;
            batchCount++;

            if (batchCount >= batchSize) {
              await batch.commit();
              batchCount = 0;
            }
          } else {
          }
        } else {
        }
      } catch (e) {
      }
    }

    // Commit final batch
    if (batchCount > 0) {
      await batch.commit();
    }


    if (updated > 0) {
    }
  } catch (e, st) {
  }
}

