const admin = require('firebase-admin');

// Try to initialize without explicit credentials (uses default credentials)
try {
    admin.initializeApp();
} catch (e) {
    console.error('Failed to initialize admin app:', e.message);
    process.exit(1);
}

const db = admin.firestore();

async function countHavells() {
    console.log('Searching for products with brand "Havells"...');
    const snapshot = await db.collection('products')
        .where('brand', '==', 'Havells')
        .get();

    console.log(`Found ${snapshot.size} products with brand "Havells".`);
    
    if (snapshot.size > 0) {
        snapshot.docs.forEach(doc => {
            console.log(` - ${doc.id}: ${doc.data().name}`);
        });
    }
}

countHavells().catch(console.error);
