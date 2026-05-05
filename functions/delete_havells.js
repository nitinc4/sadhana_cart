const admin = require('firebase-admin');

// Initialize with your project ID
admin.initializeApp({
    projectId: 'sadhana-cart'
});

const db = admin.firestore();

async function deleteHavellsProducts() {
    console.log('Searching for products with brand "Havells"...');
    
    const snapshot = await db.collection('products')
        .where('brand', '==', 'Havells')
        .get();

    if (snapshot.empty) {
        console.log('No products found with brand "Havells".');
        return;
    }

    console.log(`Found ${snapshot.size} products. Starting deletion...`);

    const batch = db.batch();
    snapshot.docs.forEach((doc) => {
        console.log(` - Deleting product: ${doc.id} (${doc.data().name})`);
        batch.delete(doc.ref);
    });

    await batch.commit();
    console.log('Successfully deleted all Havells products.');
}

deleteHavellsProducts().catch(err => {
    console.error('Error during deletion:', err.message);
    console.log('\nTIP: Make sure you are logged in to Firebase CLI (npx firebase login) or have GOOGLE_APPLICATION_CREDENTIALS set.');
});
