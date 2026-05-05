#!/usr/bin/env node
const fs = require('fs');
const path = require('path');
const admin = require('firebase-admin');

function usageAndExit() {
  console.log('Usage: node runApproveLocal.js <userId> <returnId> [--key /path/to/serviceAccount.json]');
  console.log('\nExamples:');
  console.log("  node runApproveLocal.js 4kJfaqlrhHRsIDCfhRUvhxqIP252 QsfbBIG2JEiJ7u5nqRfM --key C:\\keys\\sa.json");
  process.exit(1);
}

async function main() {
  const argv = process.argv.slice(2);
  if (argv.length < 2) {
    usageAndExit();
  }

  const userId = argv[0];
  const returnId = argv[1];

  // parse optional flags
  let keyPath = null;
  for (let i = 2; i < argv.length; i++) {
    const a = argv[i];
    if (a === '--key' || a === '-k') {
      keyPath = argv[i + 1];
      i++;
    } else if (a.startsWith('--key=')) {
      keyPath = a.split('=')[1];
    }
  }

  if (keyPath) {
    const resolved = path.resolve(keyPath);
    if (!fs.existsSync(resolved)) {
      console.error(`Service account key not found at: ${resolved}`);
      process.exit(1);
    }
    process.env.GOOGLE_APPLICATION_CREDENTIALS = resolved;
    console.log(`Using service account key: ${resolved}`);
  }

  // Ensure credentials available
  try {
    if (!process.env.GOOGLE_APPLICATION_CREDENTIALS) {
      console.warn('Warning: GOOGLE_APPLICATION_CREDENTIALS not set. The script will attempt to use application default credentials.');
    }

    if (!admin.apps.length) {
      // Initialize with application default credentials (works when GOOGLE_APPLICATION_CREDENTIALS is set)
      admin.initializeApp();
    }
  } catch (err) {
    console.error('Failed to initialize Firebase admin SDK:', err);
    console.error('Set GOOGLE_APPLICATION_CREDENTIALS to a service account JSON or provide --key /path/to/key.json');
    process.exit(1);
  }

  const db = admin.firestore();

  const summary = {
    userId,
    returnId,
    method: null,
    coinsCredited: 0,
    walletTxnId: null,
    orderUpdated: false,
    messages: [],
    success: false,
  };

  try {
    console.log(`Processing refund for user=${userId} return=${returnId}`);

    await db.runTransaction(async (tx) => {
      const returnRef = db.collection('users').doc(userId).collection('return_requests').doc(returnId);
      const returnSnap = await tx.get(returnRef);
      if (!returnSnap.exists) {
        throw new Error('Return request not found');
      }

      const data = returnSnap.data() || {};
      const refundType = (data.refundType || 'wallet').toString();
      const coinsToRefund = Math.max(0, Number(data.coinsToRefund || 0));
      const orderId = (data.orderId || '').toString();
      const walletRefunded = !!data.walletRefunded;
      const existingWalletTxnId = data.walletRefundTxnId;

      summary.method = refundType;

      // If already completed and wallet already refunded (wallet path), idempotent no-op
      if (data.status === 'refund_completed') {
        if (refundType === 'wallet' && walletRefunded) {
          summary.messages.push('Return already marked refund_completed and wallet refunded — no-op');
          summary.success = true;
          return;
        }
        // continue to attempt reconcile if status completed but wallet not refunded
      }

      if (refundType === 'wallet' && coinsToRefund > 0) {
        const usedWalletTxnId = existingWalletTxnId || `return_refund_${returnId}`;
        const walletTxRef = db.collection('users').doc(userId).collection('wallet_transactions').doc(usedWalletTxnId);
        const walletDocRef = db.collection('users').doc(userId).collection('wallet').doc('data');

        const walletTxSnap = await tx.get(walletTxRef);
        if (walletTxSnap.exists) {
          summary.messages.push(`Wallet transaction ${usedWalletTxnId} already exists — skipping credit`);
        } else {
          // read current wallet coins
          const walletSnap = await tx.get(walletDocRef);
          const currentCoins = walletSnap.exists ? Number(walletSnap.data().coins || 0) : 0;
          const newCoins = currentCoins + coinsToRefund;

          tx.set(walletDocRef, { coins: newCoins, updatedAt: admin.firestore.FieldValue.serverTimestamp() }, { merge: true });

          // Also update root user walletCoins for UI compatibility
          const rootUserRef = db.collection('users').doc(userId);
          tx.set(rootUserRef, { walletCoins: admin.firestore.FieldValue.increment(coinsToRefund), updatedAt: admin.firestore.FieldValue.serverTimestamp() }, { merge: true });

          tx.set(walletTxRef, {
            type: 'credit',
            coins: coinsToRefund,
            reason: 'return_refund',
            returnId: returnId,
            orderId: orderId,
            createdAt: admin.firestore.FieldValue.serverTimestamp(),
          });

          tx.update(returnRef, {
            walletRefunded: true,
            walletRefundTxnId: usedWalletTxnId,
            status: 'refund_completed',
            refundCompletedAt: admin.firestore.FieldValue.serverTimestamp(),
            updatedAt: admin.firestore.FieldValue.serverTimestamp(),
          });

          summary.coinsCredited = coinsToRefund;
          summary.walletTxnId = usedWalletTxnId;
          summary.messages.push(`Credited wallet ${coinsToRefund} coins, txn=${usedWalletTxnId}`);
        }
      } else {
        // Bank path or zero coins - mark processed offline and complete
        tx.update(returnRef, {
          refundProcessedOffline: true,
          status: 'refund_completed',
          refundCompletedAt: admin.firestore.FieldValue.serverTimestamp(),
          updatedAt: admin.firestore.FieldValue.serverTimestamp(),
        });
        summary.messages.push('Marked refundProcessedOffline and status refund_completed');
      }

      // Update order product return status
      if (orderId) {
        const orderRef = db.collection('users').doc(userId).collection('orders').doc(orderId);
        const orderSnap = await tx.get(orderRef);
        if (orderSnap.exists) {
          const orderData = orderSnap.data() || {};
          const products = Array.isArray(orderData.products) ? orderData.products : [];
          const updatedProducts = products.map((p) => {
            const map = Object.assign({}, p);
            const returnInfo = map.returnInfo || {};
            if (returnInfo.returnId === returnId) {
              map.returnStatus = 'refund_completed';
              map.returnInfo = {
                ...returnInfo,
                status: 'refund_completed',
                updatedAt: admin.firestore.FieldValue.serverTimestamp(),
                ...(refundType === 'wallet' ? { walletRefunded: true, ...(existingWalletTxnId ? { walletRefundTxnId: existingWalletTxnId } : {}) } : { refundProcessedOffline: true }),
              };
            }
            return map;
          });
          tx.update(orderRef, { products: updatedProducts });
          summary.orderUpdated = true;
          summary.messages.push('Order products updated with refund_completed');
        } else {
          summary.messages.push('Order doc not found, skipped order update');
        }
      }
    });

    summary.success = true;
    console.log('Transaction complete');
    console.log('SUMMARY:');
    console.log(JSON.stringify(summary, null, 2));
    process.exit(0);
  } catch (err) {
    console.error('Error processing refund:', err.message || err);
    console.error(err.stack || '');
    summary.messages.push(String(err));
    summary.success = false;
    console.log('SUMMARY:');
    console.log(JSON.stringify(summary, null, 2));
    process.exit(1);
  }
}

main();
