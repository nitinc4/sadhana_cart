// ======================================================
// 🔥 COMPLETE FIXED PRODUCTION FUNCTIONS FILE
// ======================================================

const { onRequest, onCall, HttpsError } = require("firebase-functions/v2/https");
const { onDocumentWritten } = require("firebase-functions/v2/firestore");
const admin = require("firebase-admin");
const axios = require("axios");
const { defineSecret } = require("firebase-functions/params");
const Razorpay = require("razorpay");
const express = require("express");
const cors = require("cors");


if (!admin.apps.length) {
  admin.initializeApp();
}

const db = admin.firestore();


let cachedToken = null;
let tokenExpiry = null;
const TOKEN_CACHE_DURATION = 3600000;

async function getPickupLocation() {
  try {
    console.log("🔍 Fetching global pickup location from settings/shiprocket...");
    const settingsSnap = await db.collection("settings").doc("shiprocket").get();
    if (settingsSnap.exists) {
      const data = settingsSnap.data();
      console.log("📄 Settings data found:", data);
      if (data.pickup_location && data.pickup_location.trim() !== "") {
        console.log("✅ Using pickup location from settings:", data.pickup_location);
        return data.pickup_location.trim();
      }
    } else {
      console.log("No settings/shiprocket document found.");
    }
  } catch (error) {
    console.error("Error fetching pickup location from Firestore:", error);
  }
  console.log("ℹ️ No settings found. Falling back to default: Office");
  return "Office";
}

async function getShiprocketToken() {
  const email = process.env.SHIPROCKET_EMAIL;
  const password = process.env.SHIPROCKET_PASSWORD;

  if (!email || !password) {
    console.error("Shiprocket credentials not found in env");
    throw new Error("Shiprocket credentials not found in environment variables");
  }

  if (cachedToken && tokenExpiry && Date.now() < tokenExpiry) {
    return cachedToken;
  }

  try {
    const loginRes = await axios.post(
      "https://apiv2.shiprocket.in/v1/external/auth/login",
      { email, password },
      { timeout: 10000, headers: { "Content-Type": "application/json" } }
    );

    if (!loginRes.data?.token) {
      throw new Error("No token received from Shiprocket");
    }

    cachedToken = loginRes.data.token;
    tokenExpiry = Date.now() + TOKEN_CACHE_DURATION;
    return cachedToken;
  } catch (error) {
    cachedToken = null;
    tokenExpiry = null;
    throw new Error(`Shiprocket authentication failed: ${error.response?.data?.message || error.message}`);
  }
}

// ======================================================
// 🚚 CREATE FORWARD SHIPROCKET ORDER (/adhoc)
// ======================================================
exports.createShiprocketOrder = onRequest(
  { region: "us-central1", secrets: ["SHIPROCKET_EMAIL", "SHIPROCKET_PASSWORD"], cors: true },
  async (req, res) => {
    res.set('Access-Control-Allow-Origin', '*');
    res.set('Access-Control-Allow-Methods', 'GET, POST, OPTIONS');
    res.set('Access-Control-Allow-Headers', 'Content-Type, Authorization');
    if (req.method === 'OPTIONS') { res.status(204).send(''); return; }

    try {
      const token = await getShiprocketToken();

      let pickupLocation = req.body.pickup_location && req.body.pickup_location.trim() !== ""
        ? req.body.pickup_location.trim()
        : await getPickupLocation();
      if (pickupLocation) {
        req.body.pickup_location = pickupLocation;
      } else {
        delete req.body.pickup_location;
      }

      let phone = req.body.billing_phone?.toString()?.replace(/\D/g, "") || "";
      if (phone.length < 10) {
        return res.status(400).json({ success: false, error: "Phone number must have at least 10 digits" });
      }
      phone = phone.substring(phone.length - 10);

      req.body.billing_phone = phone;
      req.body.billing_pincode = (req.body.billing_pincode || "000000").toString();
      req.body.sub_total = (req.body.sub_total || "0").toString();
      req.body.payment_method = req.body.payment_method || "Prepaid";
      req.body.length = req.body.length || 1;
      req.body.breadth = req.body.breadth || 1;
      req.body.height = req.body.height || 1;
      req.body.weight = req.body.weight || 1;

      if (!req.body.order_items?.length) {
        return res.status(400).json({ success: false, error: "order_items cannot be empty" });
      }

      req.body.order_items = req.body.order_items.map((item) => ({
        name: item.name || "Product",
        sku: item.sku || `sku_${Date.now()}`,
        units: Number(item.units) || 1,
        selling_price: (item.selling_price || "0").toString(),
      }));

      const orderRes = await axios.post(
        "https://apiv2.shiprocket.in/v1/external/orders/create/adhoc",
        req.body,
        {
          headers: { Authorization: `Bearer ${token}`, "Content-Type": "application/json" },
          timeout: 30000,
        }
      );

      return res.status(200).json(orderRes.data);
    } catch (error) {
      return res.status(error.response?.status || 500).json({
        success: false,
        error: error.response?.data?.message || error.message,
        details: error.response?.data,
      });
    }
  }
);

// ======================================================
// 🔄 CREATE SHIPROCKET RETURN ORDER (/return)
// ======================================================
exports.createShiprocketReturnOrder = onRequest(
  { region: "us-central1", secrets: ["SHIPROCKET_EMAIL", "SHIPROCKET_PASSWORD"], cors: true },
  async (req, res) => {
    res.set('Access-Control-Allow-Origin', '*');
    res.set('Access-Control-Allow-Methods', 'GET, POST, OPTIONS');
    res.set('Access-Control-Allow-Headers', 'Content-Type, Authorization');
    if (req.method === 'OPTIONS') { res.status(204).send(''); return; }

    try {
      const token = await getShiprocketToken();
      const { originalShiprocketOrderId, order_date, billing_customer_name, billing_address, billing_city, billing_pincode, billing_state, billing_country, billing_email, billing_phone, return_items, reason_for_return } = req.body;

      let pickupLocation = req.body.pickup_location && req.body.pickup_location.trim() !== ""
        ? req.body.pickup_location.trim()
        : await getPickupLocation();

      // Validate address
      if (!billing_address || billing_address.trim() === "" || billing_address === "N/A") {
        return res.status(400).json({ success: false, error: "Valid billing_address is required (cannot be N/A or empty)" });
      }
      if (!billing_city || billing_city.trim() === "" || billing_city === "N/A") {
        return res.status(400).json({ success: false, error: "Valid billing_city is required (cannot be N/A or empty)" });
      }
      if (!billing_state || billing_state.trim() === "" || billing_state === "N/A") {
        return res.status(400).json({ success: false, error: "Valid billing_state is required (cannot be N/A or empty)" });
      }
      if (!billing_pincode || billing_pincode.toString().trim() === "000000") {
        return res.status(400).json({ success: false, error: "Valid billing_pincode is required (6 digits, not 000000)" });
      }

      if (!originalShiprocketOrderId) {
        return res.status(400).json({ success: false, error: "originalShiprocketOrderId is required for return" });
      }

      let phone = billing_phone.toString().replace(/\D/g, "");
      if (phone.length < 10) {
        return res.status(400).json({ success: false, error: "billing_phone must be at least 10 digits" });
      }
      phone = phone.substring(phone.length - 10);

      const returnOrderData = {
        order_id: originalShiprocketOrderId, // ✅ ORIGINAL FORWARD ORDER ID
        order_date: order_date || new Date().toISOString().split("T")[0],
        ...(pickupLocation ? { pickup_location: pickupLocation } : {}),
        billing_customer_name: billing_customer_name || "Customer",
        billing_last_name: billing_customer_name || "Return",
        billing_address: billing_address.trim(),
        billing_city: billing_city.trim(),
        billing_pincode: billing_pincode.toString().trim(),
        billing_state: billing_state.trim(),
        billing_country: billing_country || "India",
        billing_email: billing_email || "noreply@sadhana.com",
        billing_phone: phone,
        shipping_is_billing: true,
        order_items: return_items.map((item) => ({
          name: (item.name || "Product").trim(),
          sku: item.sku || `sku_${Date.now()}`,
          units: Number(item.units) || 1,
          selling_price: (item.selling_price || "0").toString(),
        })),
        payment_method: "Return",
        sub_total: "0",
        length: 1,
        breadth: 1,
        height: 1,
        weight: 1,
        is_return: true,
        reason_for_return: reason_for_return || "Customer Return",
      };

      const returnRes = await axios.post(
        "https://apiv2.shiprocket.in/v1/external/orders/create/return",
        returnOrderData,
        {
          headers: { Authorization: `Bearer ${token}`, "Content-Type": "application/json" },
          timeout: 30000,
        }
      );

      return res.status(200).json(returnRes.data);
    } catch (error) {
      return res.status(error.response?.status || 500).json({
        success: false,
        error: error.response?.data?.message || error.message,
        details: error.response?.data,
      });
    }
  }
);

// ======================================================
// 📦 TRACK ORDER (HTTP & Callable)
// ======================================================
exports.getTrackingDetails = onRequest(
  { region: "us-central1", secrets: ["SHIPROCKET_EMAIL", "SHIPROCKET_PASSWORD"], cors: true },
  async (req, res) => {
    res.set('Access-Control-Allow-Origin', '*');
    res.set('Access-Control-Allow-Methods', 'GET, POST, OPTIONS');
    res.set('Access-Control-Allow-Headers', 'Content-Type, Authorization');
    if (req.method === 'OPTIONS') { res.status(204).send(''); return; }

    try {
      const shipmentId = req.query.shipmentId;
      if (!shipmentId) return res.status(400).json({ success: false, error: "shipmentId is required" });

      const token = await getShiprocketToken();
      const response = await axios.get(
        `https://apiv2.shiprocket.in/v1/external/courier/track/shipment/${shipmentId}`,
        { headers: { Authorization: `Bearer ${token}` } }
      );
      return res.status(200).json(response.data);
    } catch (error) {
      return res.status(500).json({ success: false, error: error.response?.data || error.message });
    }
  }
);

exports.trackOrder = onCall(
  { region: "us-central1", secrets: ["SHIPROCKET_EMAIL", "SHIPROCKET_PASSWORD"] },
  async (request) => {
    const shipmentId = request.data.shipmentId;
    if (!shipmentId) throw new Error("shipmentId is required");

    const token = await getShiprocketToken();
    const response = await axios.get(
      `https://apiv2.shiprocket.in/v1/external/courier/track/shipment/${shipmentId}`,
      { headers: { Authorization: `Bearer ${token}` } }
    );
    return response.data;
  }
);

// ======================================================
// ❌ CANCEL SHIPMENT
// ======================================================
exports.cancelShipment = onRequest(
  { region: "us-central1", secrets: ["SHIPROCKET_EMAIL", "SHIPROCKET_PASSWORD"] },
  async (req, res) => {
    try {
      const orderId = req.body.orderId;
      if (!orderId) return res.status(400).json({ success: false, message: "orderId is required" });

      const token = await getShiprocketToken();
      const response = await axios.post(
        "https://apiv2.shiprocket.in/v1/external/orders/cancel",
        { ids: [orderId] },
        { headers: { Authorization: `Bearer ${token}`, "Content-Type": "application/json" } }
      );
      return res.status(200).json({ success: true, data: response.data });
    } catch (error) {
      return res.status(500).json({ success: false, error: error.response?.data || error.message });
    }
  }
);

// ======================================================
// 🔥 SINGLE FIRESTORE TRIGGER: CREATE SHIPROCKET RETURN (FIXED)
// ✅ Uses originalShiprocketOrderId + Fixed Phone Logic
// ======================================================
exports.onReturnRequestWritten = onDocumentWritten(
  {
    region: "us-central1",
    document: "users/{userId}/return_requests/{returnId}",
    secrets: ["SHIPROCKET_EMAIL", "SHIPROCKET_PASSWORD"], // ✅ UNLOCK SECRETS FOR TRIGGER
  },
  async (event) => {
    try {
      const { userId, returnId } = event.params;
      const afterData = event.data?.after?.data?.();
      // Skip if already attempted or missing data
      if (!afterData || afterData.shiprocketOrderId || afterData.shiprocketAttempted) return;

      const newStatus = afterData.status || afterData.returnStatus;
      const prevStatus = event.data?.before?.data?.()?.status || event.data?.before?.data?.()?.returnStatus;

      console.log(`🔍 onReturnRequestWritten: Processing ${returnId}. New status: ${newStatus}`);

      // We only run this logic when an Admin approves the return
      if (prevStatus === newStatus || !["approved", "refund_approved"].includes(newStatus)) {
        return;
      }

      const orderSnap = await db.collection("users").doc(userId).collection("orders").doc(afterData.orderId).get();
      const orderDoc = orderSnap.exists ? orderSnap.data() : null;
      if (!orderDoc || !orderDoc.shiprocketOrderId) {
        console.error(`❌ Order ${afterData.orderId} not found or missing shiprocketOrderId`);
        return;
      }

      const cleanPhone = (orderDoc.phoneNumber || orderDoc.billing_phone || "").toString().replace(/\D/g, "");
      const phone = cleanPhone.length >= 10 ? cleanPhone.substring(cleanPhone.length - 10) : cleanPhone;

      // ✅ GET BACKUP PRODUCT DATA IF MISSING FROM RETURN REQUEST
      const productInOrder = (orderDoc.products || []).find(p => (p.productid || p.productId || "").toString() === afterData.productId?.toString());

      const payload = {
        order_id: orderDoc.shiprocketOrderId,
        order_date: new Date().toISOString().split("T")[0],
        pickup_customer_name: afterData.productName || productInOrder?.name || "Product",
        pickup_last_name: "",
        pickup_address: orderDoc.address || "Address missing",
        pickup_city: orderDoc.city || "City missing",
        pickup_pincode: orderDoc.pincode || "600001",
        pickup_state: orderDoc.state || "Tamil Nadu",
        pickup_country: "India",
        pickup_phone: phone,
        order_items: [{
          name: afterData.productName || productInOrder?.name || "Product",
          sku: afterData.productSku || productInOrder?.sku || "sku-return",
          units: afterData.quantity || 1,
          selling_price: Math.round(Number(afterData.refundAmount / afterData.quantity || 10)),
        }],
        length: Number(afterData.length || productInOrder?.length || 10),
        width: Number(afterData.width || productInOrder?.width || 10),
        height: Number(afterData.height || productInOrder?.height || 10),
        weight: Number(afterData.weight || productInOrder?.weight || 0.5),
        payment_method: "prepaid",
      };

      const token = await getShiprocketToken();
      const createRes = await axios.post(
        "https://apiv2.shiprocket.in/v1/external/orders/create/return",
        payload,
        { headers: { Authorization: `Bearer ${token}` } }
      );

      console.log(`✅ Shiprocket Return Created: ${createRes.data.order_id}`);

      await db.collection("users").doc(userId).collection("return_requests").doc(returnId).update({
        shiprocketOrderId: createRes.data.order_id,
        shipmentId: createRes.data.shipment_id,
        shiprocketStatus: createRes.data.status || "created",
        shiprocketAttempted: true,
        updatedAt: admin.firestore.FieldValue.serverTimestamp(),
      });

    } catch (e) {
      console.error("❌ onReturnRequestWritten error:", e.response?.data || e.message);
      // Mark as attempted to prevent infinite loops on non-recoverable errors
      if (event.params.returnId) {
        await db.collection("users").doc(event.params.userId).collection("return_requests").doc(event.params.returnId).update({
          shiprocketAttempted: true,
          shiprocketError: e.response?.data?.message || e.message
        }).catch(() => {});
      }
    }
  }
);

// ======================================================
// 📱 OTP SECTION - SYNCHRONIZED FOR APP & WEB
// ======================================================
const OTP_COLLECTION = "otps";

function generateOTP() {
  return Math.floor(100000 + Math.random() * 900000).toString();
}

exports.sendOtp = onRequest(
  {
    region: "us-central1",
    secrets: ["FAST2SMS_API_KEY"],
    cors: true
  },
  async (req, res) => {
    try {
      const phoneRaw = req.body.phone;

      if (!phoneRaw) {
        return res.status(400).json({
          success: false,
          message: "Phone number required",
        });
      }

      // Clean phone: strip any symbols and keep last 10 digits
      const phone = phoneRaw.replace(/\D/g, "").slice(-10);

      if (phone.length !== 10) {
        return res.status(400).json({
          success: false,
          message: "Invalid phone number - must be 10 digits",
        });
      }

      if (!process.env.FAST2SMS_API_KEY) {
        console.error("❌ FAST2SMS_API_KEY secret is missing from environment");
        return res.status(500).json({
          success: false,
          message: "SMS Service configuration error",
        });
      }

      const otp = generateOTP();

      // Store OTP in Firestore with 5-minute expiry
      await db.collection(OTP_COLLECTION).doc(phone).set({
        otp: otp,
        expiresAt: Date.now() + (5 * 60000),
        createdAt: admin.firestore.FieldValue.serverTimestamp()
      });

      console.log(`Sending OTP ${otp} to ${phone}`);

      // Fast2SMS API call with correct parameters (SDCART Template)
      const fastRes = await axios.post(
        "https://www.fast2sms.com/dev/bulkV2",
        {
          route: "dlt_manual",
          sender_id: "SDCART",
          message: `Dear User, your OTP for Sadhana Cart login is ${otp}. It is valid for 5 minutes. Do not share this OTP. - Sadhana Cart`,
          template_id: "1207177485290721004",
          entity_id: "1201177208523134361",
          numbers: phone,
        },
        {
          headers: {
            authorization: process.env.FAST2SMS_API_KEY,
            "Content-Type": "application/json",
          },
          timeout: 15000
        }
      );

      if (fastRes.data && fastRes.data.return === true) {
        return res.status(200).json({
          success: true,
          message: "OTP sent successfully",
        });
      } else {
        return res.status(500).json({
          success: false,
          message: fastRes.data?.message || "Failed to send OTP",
        });
      }
    } catch (error) {
      console.error("🔥 OTP send error:", error.response?.data || error.message);
      return res.status(500).json({
        success: false,
        message: "Failed to send OTP. Please try again later.",
      });
    }
  }
);

exports.verifyOtp = onRequest(
  {
    region: "us-central1",
    cors: true
  },
  async (req, res) => {
    try {
      const { phone, otp } = req.body;

      if (!phone || !otp) {
        return res.status(400).json({
          success: false,
          message: "Phone and OTP required",
        });
      }

      // Clean phone number
      const cleanPhone = phone.replace(/\D/g, "").slice(-10);

      const otpRef = db.collection(OTP_COLLECTION).doc(cleanPhone);
      const otpDoc = await otpRef.get();

      if (!otpDoc.exists) {
        return res.status(400).json({
          success: false,
          message: "OTP not found or expired",
        });
      }

      const otpData = otpDoc.data();

      // Check expiry
      if (Date.now() > otpData.expiresAt) {
        await otpRef.delete();
        return res.status(400).json({
          success: false,
          message: "OTP has expired. Please request a new one.",
        });
      }

      if (otpData.otp === otp) {
        await otpRef.delete(); // Cleanup

        let userRecord;
        try {
          // Get user by phone
          userRecord = await admin.auth().getUserByPhoneNumber("+91" + cleanPhone);
        } catch (error) {
          // If not found in Auth by phone, check Firestore users collection
          // Some users might have registered with email and later added a phone number
          const usersSnap = await db.collection("users")
            .where("contactNo", "==", parseInt(cleanPhone))
            .limit(1)
            .get();

          if (!usersSnap.empty) {
            const existingUid = usersSnap.docs[0].id;
            console.log(`Matching Firestore user found: ${existingUid}. Linking phone...`);
            try {
              userRecord = await admin.auth().updateUser(existingUid, {
                phoneNumber: "+91" + cleanPhone
              });
            } catch (updateError) {
              console.error("Error updating user phone:", updateError.message);
              // Fallback to creating a new user if update fails
              userRecord = await admin.auth().createUser({
                phoneNumber: "+91" + cleanPhone
              });
            }
          } else {
            // New user
            userRecord = await admin.auth().createUser({
              phoneNumber: "+91" + cleanPhone
            });
          }
        }

        // Generate Custom Token for Firebase Auth (Synchronizes UID with Web)
        const customToken = await admin.auth().createCustomToken(userRecord.uid);

        return res.status(200).json({
          success: true,
          message: "OTP verified successfully",
          customToken: customToken
        });
      }

      return res.status(400).json({
        success: false,
        message: "Invalid OTP. Please check and try again.",
      });
    } catch (error) {
      console.error("OTP verify error:", error.message);
      return res.status(500).json({
        success: false,
        message: "OTP verification failed. Please try again.",
      });
    }
  }
);

// ======================================================
// 💰 MANUAL REFUND (CALLABLE)
// ======================================================
exports.completeRefund = onCall(
  { region: "us-central1" },
  async (request) => {
    const { userId, returnId } = request.data;

    if (!userId || !returnId) {
      throw new Error("Missing parameters");
    }

    await processRefund(userId, returnId);

    return { success: true };
  }
);

// ======================================================
// 🔥 AUTO REFUND TRIGGER (FIRESTORE)
// ======================================================
exports.autoCompleteRefund = onDocumentWritten(
  {
    document: "users/{userId}/return_requests/{returnId}",
    region: "us-central1",
  },
  async (event) => {
    const after = event.data?.after?.data?.();
    const before = event.data?.before?.data?.();

    if (!after) return;

    const newStatus = after.status || after.returnStatus;
    const oldStatus = before?.status || before?.returnStatus;

    if (!newStatus || oldStatus === newStatus) return;

    console.log(`🔥 AUTO REFUND TRIGGERED for ${event.params.returnId}. New status: ${newStatus}`);

    // 🔥 AUTO REFUND triggers on either status
    const isRefundApproved = newStatus === "refund_approved";
    const isPickupDone = newStatus === "pickup_completed";

    if (!isRefundApproved && !isPickupDone) return;

    console.log(`🔥 AUTO REFUND TRIGGERED: Status is ${newStatus}`);

    await processRefund(event.params.userId, event.params.returnId);

    console.log("✅ Refund processed automatically");
  }
);

// ======================================================
// 🤑 CREATE RAZORPAY ORDER (Callable)
// ======================================================
exports.createRazorpayOrderLive = onCall(
  { region: "us-central1", secrets: ["RAZORPAY_KEY_ID", "RAZORPAY_KEY_SECRET"] },
  async (request) => {
    try {
      const { amount, currency, receipt } = request.data;
      if (!amount) throw new Error("Amount is required");

      const rzp = new Razorpay({
        key_id: "rzp_live_SRuwxqek1NJhN6",
        key_secret: "1n2465zK2hL2D29jOhxU7SFA"
      });

      const options = {
        amount: Math.round(Number(amount) * 100), // convert rupees to paise
        currency: currency || "INR",
        receipt: receipt || `receipt_${Date.now()}`,
      };

      const order = await rzp.orders.create(options);
      return { success: true, orderId: order.id, rawData: order };
    } catch (e) {
      console.error("Razorpay order error:", e);
      throw new HttpsError("internal", e.message || "Failed to create razorpay order");
    }
  }
);

const app = express();
async function processRefund(userId, returnId) {
  console.log(`💰 Starting processRefund for User: ${userId}, Return: ${returnId}`);
  const userRef = db.collection("users").doc(userId);
  const returnRef = userRef.collection("return_requests").doc(returnId);

  await db.runTransaction(async (tx) => {
    const returnSnap = await tx.get(returnRef);
    if (!returnSnap.exists) {
      console.error("❌ Return request document not found in return_requests collection");
      throw new Error("Return document not found");
    }

    const data = returnSnap.data();
    const currentStatus = data.status || data.returnStatus;

    if (currentStatus === "refund_completed") {
      console.log("ℹ️ Refund already completed, skipping.");
      return;
    }

    // 🔥 ELITE MAPPING: Check every possible variation to ensure nothing is missed
    const rawRefundAmount = data.refundAmount || data.amount || data.totalAmount || data.refund_amount || data.payableAmount || 0;
    const rawCoinsToRefund = data.coinsToRefund || data.usedCoins || data.coins || 0;

    const refundAmount = Number(rawRefundAmount);
    const coinsToRefund = Number(rawCoinsToRefund);
    const totalRefundCoins = Math.round(refundAmount + coinsToRefund);

    console.log(`💰 [REFUND CALC] User: ${userId} | Cash: ${refundAmount} | Coins: ${coinsToRefund} | Total: ${totalRefundCoins}`);

    const refundType = data.refundType || "wallet";
    const orderId = data.orderId;
    const productId = data.productId || data.productid;

    const orderRef = userRef.collection("orders").doc(orderId);
    const orderSnap = await tx.get(orderRef);

    if (refundType === "wallet" && totalRefundCoins > 0) {
      const walletRef = userRef.collection("wallet").doc("data");
      const walletTxnRef = userRef.collection("wallet_transactions").doc(`return_refund_${returnId}`);
      const notificationRef = userRef.collection("notifications").doc();

      // 1. Update root user doc & sync BOTH balance fields
      tx.set(userRef, {
        walletBalance: admin.firestore.FieldValue.increment(totalRefundCoins),
        walletCoins: admin.firestore.FieldValue.increment(totalRefundCoins),
        updatedAt: admin.firestore.FieldValue.serverTimestamp(),
      }, { merge: true });

      // 2. Update wallet data doc (coins)
      tx.set(walletRef, {
        coins: admin.firestore.FieldValue.increment(totalRefundCoins),
        updatedAt: admin.firestore.FieldValue.serverTimestamp(),
      }, { merge: true });

      // 3. Log transaction
      tx.set(walletTxnRef, {
        type: "credit",
        coins: totalRefundCoins,
        amount: totalRefundCoins,
        reason: `Full Refund for Order #${orderId}`,
        returnId,
        orderId,
        createdAt: admin.firestore.FieldValue.serverTimestamp(),
      });

      // 4. Notify user
      tx.set(notificationRef, {
        title: "Refund Credited! 💰",
        message: `₹${totalRefundCoins} has been added to your wallet for the returned item from Order #${orderId}.`,
        type: "refund_completed",
        referenceId: returnId,
        read: false,
        createdAt: admin.firestore.FieldValue.serverTimestamp(),
      });
      
      console.log(`✅ Success: Added ${totalRefundCoins} to wallet for User ${userId}`);
    } else {
      console.warn(`⚠️ Skipping Wallet Credit: Type(${refundType}), Total(${totalRefundCoins})`);
    }

    // Update Statuses
    tx.update(returnRef, {
      status: "refund_completed",
      returnStatus: "refund_completed", // sync both fields
      refundCompletedAt: admin.firestore.FieldValue.serverTimestamp(),
      updatedAt: admin.firestore.FieldValue.serverTimestamp(),
    });

    if (orderSnap.exists) {
      const products = orderSnap.data().products || [];
      const updatedProducts = products.map((p) => {
        const pId = (p.productid || p.productId || "").toString();
        const targetPId = (productId || "").toString();
        
        if (pId === targetPId) {
          return {
            ...p,
            returnStatus: "refund_completed",
          };
        }
        return p;
      });

      tx.update(orderRef, { products: updatedProducts });
    }
  });
}


exports.createShiprocketReturnAdmin = onRequest(
  {
    region: "us-central1",
    secrets: ["SHIPROCKET_EMAIL", "SHIPROCKET_PASSWORD", "ADMIN_SECRET"],
  },
  async (req, res) => {
    try {
      const adminSecret = process.env.ADMIN_SECRET;
      const provided = req.headers["x-admin-secret"] || req.query.admin_secret;
      if (!adminSecret || provided !== adminSecret) {
        return res
          .status(401)
          .json({ success: false, error: "Unauthorized - invalid admin secret" });
      }

      const { userId, returnId } = req.body || req.query;
      if (!userId || !returnId) {
        return res
          .status(400)
          .json({ success: false, error: "userId and returnId are required" });
      }

      const returnRef = db
        .collection("users")
        .doc(userId)
        .collection("return_requests")
        .doc(returnId);
      const returnSnap = await returnRef.get();
      if (!returnSnap.exists) {
        return res
          .status(404)
          .json({ success: false, error: "Return request not found" });
      }

      const returnData = returnSnap.data();
      if (returnData.shiprocketOrderId || returnData.shipmentId) {
        return res.status(200).json({
          success: true,
          message: "Shiprocket order already exists",
          data: {
            shiprocketOrderId: returnData.shiprocketOrderId,
            shipmentId: returnData.shipmentId,
          },
        });
      }

      const orderSnap = await db
        .collection("users")
        .doc(userId)
        .collection("orders")
        .doc(returnData.orderId)
        .get();
      const orderDoc = orderSnap.exists ? orderSnap.data() : null;
      if (!orderDoc) {
        return res
          .status(400)
          .json({ success: false, error: "Order document not found" });
      }

      const originalShiprocketOrderId = orderDoc.shiprocketOrderId;
      if (!originalShiprocketOrderId) {
        return res.status(400).json({
          success: false,
          error: "No original shiprocketOrderId found in order document"
        });
      }

      const cleanPhone = (orderDoc.phoneNumber || "").toString().replace(/\D/g, "");
      const phone = cleanPhone.length >= 10
        ? cleanPhone.substring(cleanPhone.length - 10)
        : cleanPhone;

      const payload = {
        order_id: originalShiprocketOrderId,
        order_date: new Date().toISOString().split("T")[0],
        billing_customer_name: returnData.userName || "Customer",
        billing_address: orderDoc.addressLine || "",
        billing_city: orderDoc.city || "",
        billing_pincode: orderDoc.shippingPincode || "",
        billing_state: orderDoc.state || "",
        billing_country: orderDoc.country || "India",
        billing_phone: phone, // ✅ FIXED
        billing_email: orderDoc.billing_email || returnData.email || "noreply@sadhana.com",
        shipping_is_billing: true,
        order_items: [{
          name: returnData.productName || "Returned Item",
          sku: returnData.productId || `sku_${Date.now()}`,
          units: returnData.quantity || 1,
          selling_price: (returnData.refundAmount || 0).toString(),
        }],
        payment_method: "Return",
        sub_total: "0",
        length: 1, breadth: 1, height: 1, weight: 1,
        is_return: true,
        reason_for_return: returnData.reason || "Customer Return",
      };

      const token = await getShiprocketToken();
      const shipRes = await axios.post(
        "https://apiv2.shiprocket.in/v1/external/orders/create/return",
        payload,
        {
          headers: {
            Authorization: `Bearer ${token}`,
            "Content-Type": "application/json",
          },
          timeout: 30000,
        }
      );

      await returnRef.update({
        shiprocketOrderId: shipRes.data.order_id,
        shipmentId: shipRes.data.shipment_id,
        shiprocketStatus: shipRes.data.status || "created",
        shiprocketRawResponse: shipRes.data,
        shiprocketCreatedAt: admin.firestore.FieldValue.serverTimestamp(),
        shiprocketAttempted: true,
      });

      return res.status(200).json({ success: true, data: shipRes.data });
    } catch (e) {
      console.error("createShiprocketReturnAdmin error:", e);
      return res.status(500).json({ success: false, error: e.message });
    }
  }
);
const {
  sendEmailOtp,
} = require("./email_auth");

exports.sendEmailOtp = sendEmailOtp;

exports.verifyEmailOtp = onCall(
  { region: "us-central1", enforceAppCheck: false },
  async (request) => {
    const { email, otp } = request.data || {};

    if (!email || !otp) {
      throw new HttpsError("invalid-argument", "Email and OTP are required");
    }

    try {
      const otpDoc = await db.collection("email_otps").doc(email).get();

      if (!otpDoc.exists) {
        throw new HttpsError("not-found", "No OTP record found for this email. Try sending a new one.");
      }

      const data = otpDoc.data();

      // Check expiration
      if (Date.now() > data.expiresAt) {
        await db.collection("email_otps").doc(email).delete();
        throw new HttpsError("deadline-exceeded", "Verification code has expired. Please request a new one.");
      }

      // Check OTP match
      if (data.otp !== otp) {
        throw new HttpsError("permission-denied", "Incorrect verification code.");
      }

      // Success! Delete OTP
      await db.collection("email_otps").doc(email).delete();

      // Update Firebase Auth status if user exists
      try {
        const user = await admin.auth().getUserByEmail(email);
        if (user) {
          await admin.auth().updateUser(user.uid, {
            emailVerified: true
          });
          console.log(`✅ [verifyEmailOtp] User ${user.uid} marked as verified.`);
        }
      } catch (e) {
        console.log("ℹ️ [verifyEmailOtp] User not found in Auth, skipping status update.");
      }

      return { success: true, message: "Email verified successfully!" };

    } catch (error) {
      console.error("❌ [verifyEmailOtp] Error:", error.message);
      if (error instanceof HttpsError) throw error;
      throw new HttpsError("internal", `Verification error: ${error.message}`);
    }
  }
);


exports.createRazorpayOrderLive = onCall(
  {
    region: "us-central1",
    enforceAppCheck: false,
  },
  async (request) => {
    try {
      const { amount, currency = "INR", receipt } = request.data;
      if (!amount) throw new Error("Amount is required");

      const KEY_ID = "rzp_live_SRuwxqek1NJhN6";
      const KEY_SECRET = "BqBBHF6z6q105tYnsuEPporm";

      const razorpay = new Razorpay({ key_id: KEY_ID, key_secret: KEY_SECRET });

      const order = await razorpay.orders.create({
        amount: Math.round(Number(amount) * 100),
        currency: currency,
        receipt: receipt || `receipt_${Date.now()}`,
      });

      return { success: true, orderId: order.id, amount: order.amount, currency: order.currency };
    } catch (error) {
      console.error("Razorpay error:", error.message);
      return { success: false, error: error.message };
    }
  }
);


exports.getRazorpayOffersLive = onCall(
  {
    region: "us-central1",
    enforceAppCheck: false,
  },
  async (request) => {
    try {
      const offersSnap = await db.collection("coupons").where("isActive", "==", true).get();
      const offers = [];
      offersSnap.forEach(doc => {
        const data = doc.data();
        offers.push({
          id: doc.id,
          title: data.code || "Special Offer",
          description: data.description || "",
          discountPercent: data.discountType === "percentage" ? Number(data.discountValue || 0) : 0,
          discountAmount: data.discountType === "fixed" ? Number(data.discountValue || 0) : 0,
          minOrderAmount: Number(data.minOrderAmount || 0),
          isBankOffer: data.isBankOffer || false,
          bankName: data.bankName || null,
        });
      });
      return { success: true, offers: offers };
    } catch (error) {
      console.error("Error fetching offers:", error);
      return { success: false, error: "Error fetching offers" };
    }
  }
);
