// ======================================================
// 🔐 CHECK RAZORPAY SECRETS CONFIGURATION
// ======================================================
// Run this file with: node functions/check_secrets.js
// This helps debug credential configuration issues

const fs = require('fs');
const path = require('path');

console.log('🔍 Checking Razorpay Secrets Configuration\n');

// Check if .env.local exists
const envLocalPath = path.join(__dirname, '.env.local');
if (fs.existsSync(envLocalPath)) {
  console.log('✅ .env.local file found');
  const content = fs.readFileSync(envLocalPath, 'utf8');
  const lines = content.split('\n');

  let keyIdFound = false;
  let secretKeyFound = false;

  lines.forEach(line => {
    if (line.startsWith('RAZORPAY_KEY_ID=')) {
      keyIdFound = true;
      const value = line.substring('RAZORPAY_KEY_ID='.length);
      console.log(`✓ RAZORPAY_KEY_ID present: ${value ? '✅ (has value)' : '❌ (empty)'}`);
      if (value.includes(' ')) console.warn('  ⚠️  WARNING: Contains spaces!');
      if (value.length > 0) console.log(`  Length: ${value.length} chars`);
    }
    if (line.startsWith('RAZORPAY_SECRET_KEY=')) {
      secretKeyFound = true;
      const value = line.substring('RAZORPAY_SECRET_KEY='.length);
      console.log(`✓ RAZORPAY_SECRET_KEY present: ${value ? '✅ (has value)' : '❌ (empty)'}`);
      if (value.includes(' ')) console.warn('  ⚠️  WARNING: Contains spaces!');
      if (value.length > 0) console.log(`  Length: ${value.length} chars`);
    }
  });

  if (!keyIdFound) console.warn('⚠️  RAZORPAY_KEY_ID not found in .env.local');
  if (!secretKeyFound) console.warn('⚠️  RAZORPAY_SECRET_KEY not found in .env.local');

} else {
  console.log('.env.local file NOT found');
  console.log('Create it with: echo "RAZORPAY_KEY_ID=your_key_id" > .env.local');
  console.log('                   echo "RAZORPAY_SECRET_KEY=your_secret_key" >> .env.local');
}

// Check Firebase Secret Manager
console.log('\n📋 To verify secrets in Firebase Secret Manager:');
console.log('   gcloud secrets list');
console.log('   gcloud secrets versions access latest --secret=RAZORPAY_KEY_ID');
console.log('   gcloud secrets versions access latest --secret=RAZORPAY_SECRET_KEY');

console.log('\n🚀 To deploy with secrets:');
console.log('   firebase deploy --only functions:createRazorpayOrder');

console.log('\n📚 Firebase Secrets Documentation:');
console.log('   https://firebase.google.com/docs/functions/config-env#secret_manager');

