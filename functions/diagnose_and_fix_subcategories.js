// Firebase Cloud Function to diagnose and fix subcategory mismatches
// Deploy this to Firebase Cloud Functions

const functions = require('firebase-functions');
const admin = require('firebase-admin');
const db = admin.firestore();

// HTTP-triggered diagnostic function
exports.diagnoseSubcategoriesMismatch = functions.https.onCall(async (data, context) => {
  try {
    const results = {
      timestamp: new Date().toISOString(),
      subcategories: [],
      productsAnalysis: [],
      mismatchesSummary: [],
      recommendations: []
    };

    // Step 1: Get all subcategories
    console.log('Step 1: Fetching all subcategories...');
    const subcatSnapshot = await db.collection('subcategory').get();

    const subcatsByCategory = {};
    for (const doc of subcatSnapshot.docs) {
      const data = doc.data();
      const category = data.category || '';
      const name = data.name || '';

      if (!subcatsByCategory[category]) {
        subcatsByCategory[category] = [];
      }

      subcatsByCategory[category].push({
        id: doc.id,
        name: name,
        data: data
      });

      results.subcategories.push({
        id: doc.id,
        category: category,
        name: name
      });
    }

    // Step 2: Sample products and check subcategory matches
    console.log('Step 2: Sampling products and checking subcategory matches...');
    const productsSnapshot = await db.collection('products')
      .limit(100)
      .get();

    const productsWithIssues = {};

    for (const doc of productsSnapshot.docs) {
      const data = doc.data();
      const productCategory = data.category || '';
      const productSubcategory = data.subcategory || '';

      if (!productSubcategory) {
        continue; // Skip products with no subcategory
      }

      // Check if subcategory matches exist
      const expectedSubcats = subcatsByCategory[productCategory] || [];
      let foundMatch = false;

      // Normalize strings for comparison
      const normalizedProductSubcat = (productSubcategory).toString().toLowerCase().trim();

      for (const subcat of expectedSubcats) {
        const normalizedSubcatName = subcat.name.toLowerCase().trim();
        if (normalizedSubcatName === normalizedProductSubcat) {
          foundMatch = true;
          break;
        }
      }

      if (!foundMatch) {
        if (!productsWithIssues[productCategory]) {
          productsWithIssues[productCategory] = {};
        }
        if (!productsWithIssues[productCategory][productSubcategory]) {
          productsWithIssues[productCategory][productSubcategory] = [];
        }

        productsWithIssues[productCategory][productSubcategory].push({
          id: doc.id,
          name: data.name || 'NO NAME',
          productSubcategory: productSubcategory,
          expectedSubcats: expectedSubcats.map(s => s.name)
        });
      }
    }

    // Step 3: Generate recommendations
    console.log('Step 3: Generating recommendations...');

    for (const category of Object.keys(productsWithIssues)) {
      for (const subcatName of Object.keys(productsWithIssues[category])) {
        const products = productsWithIssues[category][subcatName];
        const recommendation = {
          issue: `Products with uncategorized subcategory: "${subcatName}" in "${category}"`,
          productCount: products.length,
          action: `Create subcategory document in 'subcategory' collection with name="${subcatName}" and category="${category}"`,
          example: {
            category: category,
            name: subcatName,
            createdAt: admin.firestore.Timestamp.now(),
            updatedAt: admin.firestore.Timestamp.now()
          }
        };

        results.mismatchesSummary.push(recommendation);
        results.recommendations.push(recommendation);
      }
    }

    return {
      success: true,
      summary: {
        totalSubcategories: results.subcategories.length,
        totalProductsSampled: productsSnapshot.size,
        mismatchedCategories: Object.keys(productsWithIssues).length,
        totalMismatches: Object.values(productsWithIssues)
          .reduce((sum, cat) => sum + Object.values(cat)
            .reduce((catSum, prods) => catSum + prods.length, 0), 0)
      },
      details: results
    };
  } catch (error) {
    console.error('Error:', error);
    return {
      success: false,
      error: error.message
    };
  }
});

// HTTP-triggered fix function (creates missing subcategories)
exports.fixMissingSubcategories = functions.https.onCall(async (data, context) => {
  try {
    // Require admin context for safety
    if (!context.auth) {
      throw new Error('Must be authenticated');
    }

    const fixData = data || {};
    const categoryName = fixData.category || '';
    const subcategoryName = fixData.subcategoryName || '';

    if (!categoryName || !subcategoryName) {
      throw new Error('category and subcategoryName are required');
    }

    // Check if it already exists
    const existingQuery = await db.collection('subcategory')
      .where('category', '==', categoryName)
      .where('name', '==', subcategoryName)
      .limit(1)
      .get();

    if (!existingQuery.empty) {
      return {
        success: true,
        message: 'Subcategory already exists',
        id: existingQuery.docs[0].id,
        data: existingQuery.docs[0].data()
      };
    }

    // Create it
    const now = admin.firestore.Timestamp.now();
    const docRef = await db.collection('subcategory').add({
      category: categoryName,
      name: subcategoryName,
      createdAt: now,
      updatedAt: now
    });

    return {
      success: true,
      message: 'Subcategory created successfully',
      id: docRef.id,
      data: {
        category: categoryName,
        name: subcategoryName,
        createdAt: now,
        updatedAt: now
      }
    };
  } catch (error) {
    console.error('Error:', error);
    return {
      success: false,
      error: error.message
    };
  }
});

