const { onCall } = require("firebase-functions/v2/https");
const admin = require("firebase-admin");
const Razorpay = require("razorpay");

// Initialize admin if not already initialized
if (!admin.apps.length) {
  admin.initializeApp();
}

const db = admin.firestore();

exports.createRazorpayOrderNew = onCall(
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
      console.error("❌ Razorpay error:", error.message);
      return { success: false, error: error.message };
    }
  }
);

exports.getRazorpayOffersNew = onCall(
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
