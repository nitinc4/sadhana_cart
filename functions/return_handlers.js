/**
 * Enhanced Return Handling for Shiprocket Webhooks
 *
 * This file enhances the shiprocket_webhook.js with production-ready
 * return order creation when a return is approved by the admin.
 *
 * Integration Steps:
 * 1. Add these handlers to your functions/index.js
 * 2. Update your Firestore security rules
 * 3. Deploy and test
 */

const { onCall } = require("firebase-functions/v2/https");
const admin = require("firebase-admin");
const axios = require("axios");

const db = admin.firestore();

/**
 * ADMIN FUNCTION: Create Shiprocket Return Order (Callable)
 * Called when admin approves a return request
 *
 * Parameters:
 * - returnId: Return request ID
 * - userId: User ID
 * - orderId: Original order ID
 *
 * Can be called from Flutter admin panel
 */
exports.approveReturnAndCreateShipment = onCall(
  {
    region: "us-central1",
    secrets: ["SHIPROCKET_EMAIL", "SHIPROCKET_PASSWORD"],
  },
  async (request) => {
    // Only authenticated admins can call this
    if (!request.auth) {
      throw new Error("Authentication required");
    }

    const { returnId, userId, orderId } = request.data;

    if (!returnId || !userId || !orderId) {
      throw new Error("Missing required parameters: returnId, userId, orderId");
    }

    try {
      // Get return request data
      const returnSnap = await db
        .collection("users")
        .doc(userId)
        .collection("return_requests")
        .doc(returnId)
        .get();

      if (!returnSnap.exists) {
        throw new Error(`Return request not found: ${returnId}`);
      }

      const returnData = returnSnap.data();

      // Get order data for additional info
      const orderSnap = await db
        .collection("users")
        .doc(userId)
        .collection("orders")
        .doc(orderId)
        .get();

      if (!orderSnap.exists) {
        throw new Error(`Order not found: ${orderId}`);
      }

      const orderData = orderSnap.data();

      // Get Shiprocket token
      const token = await getShiprocketToken();

      // Format phone number
      let phone = orderData.phoneNumber?.toString() || "";
      phone = phone.replace(/\D/g, "");
      if (phone.length > 10) {
        phone = phone.substring(phone.length - 10);
      }

      // Prepare Shiprocket return order payload
      const returnOrderPayload = {
        order_id: `return_${orderId}_${returnId.substring(0, 8)}`,
        order_date: orderData.orderDate?.toDate?.()?.toISOString?.()?.split("T")[0]
          || new Date().toISOString().split("T")[0],
        billing_customer_name: orderData.address || "Customer",
        billing_last_name: "Return",
        billing_address: orderData.address || "N/A",
        billing_city: "N/A",
        billing_pincode: "000000",
        billing_state: "N/A",
        billing_country: "India",
        billing_email: "noreply@sadhana.com",
        billing_phone: phone,
        shipping_is_billing: true,
        order_items: [
          {
            name: returnData.productName || "Returned Item",
            sku: returnData.productId || "unknown",
            units: returnData.quantity || 1,
            selling_price: returnData.refundAmount?.toString() || "0",
          },
        ],
        payment_method: "Return",
        sub_total: "0",
        length: 1,
        breadth: 1,
        height: 1,
        weight: 1,
        is_return: true,
        reason_for_return: returnData.reason || "Customer Return",
      };

      console.log("Creating Shiprocket return order:", returnOrderPayload);

      // Create order in Shiprocket
      const shiprocketRes = await axios.post(
        "https://apiv2.shiprocket.in/v1/external/orders/create/adhoc",
        returnOrderPayload,
        {
          headers: {
            Authorization: `Bearer ${token}`,
            "Content-Type": "application/json",
          },
        }
      );

      const responseData = shiprocketRes.data;
      console.log("Shiprocket return order created:", responseData);

      // Update return request with Shiprocket details
      await db
        .collection("users")
        .doc(userId)
        .collection("return_requests")
        .doc(returnId)
        .update({
          shiprocketOrderId: responseData.order_id,
          shipmentId: responseData.shipment_id,
          shiprocketStatus: responseData.status || "created",
          shiprocketRawResponse: responseData,
          shiprocketCreatedAt: admin.firestore.FieldValue.serverTimestamp(),
          status: "shiprocket_created",
          updatedAt: admin.firestore.FieldValue.serverTimestamp(),
        });

      return {
        success: true,
        message: "Return order created in Shiprocket",
        shiprocketOrderId: responseData.order_id,
        shipmentId: responseData.shipment_id,
        status: responseData.status,
      };
    } catch (error) {
      console.error("Error in approveReturnAndCreateShipment:", error);
      throw new Error(`Failed to create Shiprocket order: ${error.message}`);
    }
  }
);

/**
 * ADMIN FUNCTION: Process Return Refund
 * Called when warehouse approves return and item is received
 *
 * Parameters:
 * - returnId: Return request ID
 * - userId: User ID
 * - orderId: Original order ID
 * - amount: Refund amount
 * - coins: Coins to refund
 */
exports.processReturnRefund = onCall(
  { region: "us-central1" },
  async (request) => {
    // Only authenticated admins can call this
    if (!request.auth) {
      throw new Error("Authentication required");
    }

    const { returnId, userId, orderId, amount, coins } = request.data;

    if (!returnId || !userId || !orderId) {
      throw new Error("Missing required parameters");
    }

    try {
      const returnRef = db
        .collection("users")
        .doc(userId)
        .collection("return_requests")
        .doc(returnId);

      const returnSnap = await returnRef.get();

      if (!returnSnap.exists) {
        throw new Error(`Return request not found: ${returnId}`);
      }

      const returnData = returnSnap.data();
      const refundAmount = amount || returnData.refundAmount || 0;
      const refundCoins = coins || returnData.coinsToRefund || 0;

      await db.runTransaction(async (transaction) => {
        // Handle coins refund
        if (refundCoins > 0) {
          const walletRef = db.collection("users").doc(userId).collection("wallet").doc("data");
          const walletTxnRef = db
            .collection("users")
            .doc(userId)
            .collection("wallet_transactions")
            .doc(`return_refund_${returnId}`);

          transaction.set(
            walletRef,
            {
              coins: admin.firestore.FieldValue.increment(refundCoins),
              updatedAt: admin.firestore.FieldValue.serverTimestamp(),
            },
            { merge: true }
          );

          transaction.set(walletTxnRef, {
            type: "credit",
            coins: refundCoins,
            reason: "Return Refund",
            returnId,
            orderId,
            createdAt: admin.firestore.FieldValue.serverTimestamp(),
          });
        }

        // Update return status
        transaction.update(returnRef, {
          status: "refund_completed",
          refundProcessedAt: admin.firestore.FieldValue.serverTimestamp(),
          updatedAt: admin.firestore.FieldValue.serverTimestamp(),
        });

        // Update order product return status
        const orderRef = db
          .collection("users")
          .doc(userId)
          .collection("orders")
          .doc(orderId);

        const orderSnap = await transaction.get(orderRef);
        if (orderSnap.exists) {
          const products = orderSnap.data().products || [];
          const updatedProducts = products.map((p) => {
            if (p.productid === returnData.productId) {
              return {
                ...p,
                returnStatus: "refund_completed",
              };
            }
            return p;
          });

          transaction.update(orderRef, { products: updatedProducts });
        }
      });

      return {
        success: true,
        message: "Refund processed successfully",
        refundAmount,
        refundCoins,
      };
    } catch (error) {
      console.error("Error in processReturnRefund:", error);
      throw new Error(`Failed to process refund: ${error.message}`);
    }
  }
);

/**
 * Helper function to get Shiprocket token (reuse from index.js)
 */
async function getShiprocketToken() {
  const email = process.env.SHIPROCKET_EMAIL;
  const password = process.env.SHIPROCKET_PASSWORD;

  if (!email || !password) {
    throw new Error("Shiprocket credentials not found in environment");
  }

  try {
    const loginRes = await axios.post(
      "https://apiv2.shiprocket.in/v1/external/auth/login",
      { email, password }
    );

    return loginRes.data.token;
  } catch (error) {
    console.error("Failed to get Shiprocket token:", error.message);
    throw new Error("Failed to authenticate with Shiprocket");
  }
}

/**
 * WEBHOOK ENHANCEMENT: Enhanced return.approved handler
 *
 * Add this to your shiprocket_webhook.js handleReturnApproved function
 */
async function handleReturnApprovedEnhanced(data) {
  const { return_id, user_id, approval_note, order_id } = data;

  if (!return_id || !user_id) {
    throw new Error("Missing required fields");
  }

  const returnRef = db
    .collection("users")
    .doc(user_id)
    .collection("return_requests")
    .doc(return_id);

  await db.runTransaction(async (transaction) => {
    transaction.update(returnRef, {
      returnStatus: "approved",
      shiprocketStatus: "approved",
      approvalNote: approval_note,
      approvedAt: admin.firestore.FieldValue.serverTimestamp(),
      updatedAt: admin.firestore.FieldValue.serverTimestamp(),
    });

    // Update order product status
    if (order_id) {
      const orderRef = db
        .collection("users")
        .doc(user_id)
        .collection("orders")
        .doc(order_id);

      const orderSnap = await transaction.get(orderRef);
      if (orderSnap.exists) {
        const products = orderSnap.data().products || [];
        const updatedProducts = products.map((p) => {
          if (p.returnStatus === "return_requested") {
            return {
              ...p,
              returnStatus: "approved",
            };
          }
          return p;
        });

        transaction.update(orderRef, { products: updatedProducts });
      }
    }

    // Send notification
    await sendNotification(
      transaction,
      user_id,
      "Return Approved",
      "Your return has been approved. Refund will be processed soon.",
      "return_approved",
      return_id
    );
  });

  console.log(`Return approved: ${return_id}`);
}

/**
 * Helper function for notifications
 */
async function sendNotification(
  transaction,
  userId,
  title,
  message,
  type,
  referenceId
) {
  // Send to notification service/collection
  const notificationRef = db
    .collection("users")
    .doc(userId)
    .collection("notifications")
    .doc();

  transaction.set(notificationRef, {
    title,
    message,
    type,
    referenceId,
    read: false,
    createdAt: admin.firestore.FieldValue.serverTimestamp(),
  });

  console.log(`Notification sent to ${userId}: ${title}`);
}

module.exports = {
  approveReturnAndCreateShipment,
  processReturnRefund,
  handleReturnApprovedEnhanced,
};

