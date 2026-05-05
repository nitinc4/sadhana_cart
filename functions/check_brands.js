const admin = require('firebase-admin');
const path = require('path');

// Use the provided service account key
const serviceAccountPath = 'c:\\Users\\nitin\\Downloads\\sadhana-cart-firebase-adminsdk-fbsvc-ccc6e9b646.json';

if (!admin.apps.length) {
  admin.initializeApp({
    credential: admin.credential.applicationDefault()
  });
}

const db = admin.firestore();

async function checkBrands() {
  console.log('Fetching unique brands from products collection...');
  const snapshot = await db.collection('products').get();
  
  const brands = new Set();
  const havellsProducts = [];

  snapshot.forEach(doc => {
    const data = doc.data();
    const brand = data.brand || data.Brand || data.brand_name || '';
    if (brand) {
      brands.add(brand);
      if (brand.toLowerCase().includes('havell')) {
        havellsProducts.push({ id: doc.id, name: data.name, brand: brand });
      }
    }
  });

  console.log('Unique brands found:', Array.from(brands));
  console.log('Havells-related products found:', havellsProducts.length);
  havellsProducts.forEach(p => console.log(` - [${p.id}] ${p.name} (Brand: ${p.brand})`));

  if (havellsProducts.length > 0) {
    console.log('\nDo you want to delete these? (Run the delete script again with case-insensitive check if needed)');
  }
}

checkBrands().catch(console.error);
