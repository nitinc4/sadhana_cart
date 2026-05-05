const { onCall, HttpsError } = require("firebase-functions/v2/https");
const admin = require("firebase-admin");
const axios = require("axios");

const db = admin.firestore();

/**
 * Generates a 6-digit OTP
 */
function generateOTP() {
  return Math.floor(100000 + Math.random() * 900000).toString();
}

/**
 * SEND EMAIL OTP
 */
exports.sendEmailOtp = onCall(
  { region: "us-central1", enforceAppCheck: false },
  async (request) => {
    const { email } = request.data || {};

    if (!email) {
      throw new HttpsError("invalid-argument", "Email is required");
    }

    console.log(`📧 [sendEmailOtp] Preparing to send OTP to: ${email}`);

    // EmailJS Credentials
    const SERVICE_ID = "service_28nbyr8";
    const TEMPLATE_ID = "template_2d8b9op";
    const PUBLIC_KEY = "BC9CJEdLpemI19ubS";
    const PRIVATE_KEY = "yJ7Rwl1V6BrLQUquKTNdB";

    const otp = generateOTP();

    try {
      // 1. Store OTP in Firestore
      await db.collection("email_otps").doc(email).set({
        otp: otp,
        createdAt: admin.firestore.FieldValue.serverTimestamp(),
        expiresAt: Date.now() + 15 * 60 * 1000 // 15 minutes
      });

      // 2. EmailJS Payload
      // Your template expects {{passcode}} and {{time}}
      const expiresAt = new Date(Date.now() + 15 * 60 * 1000); // 15 minutes from now
      const formattedTime = expiresAt.toLocaleTimeString('en-US', { hour: '2-digit', minute: '2-digit' });
      const emailjsData = {
        service_id: SERVICE_ID,
        template_id: TEMPLATE_ID,
        user_id: PUBLIC_KEY,
        accessToken: PRIVATE_KEY,
        template_params: {
          passcode: otp, // matches {{passcode}} in your template
          time: formattedTime, // matches {{time}} in your template
          email: email // Use 'email' to match your template's 'To Email' field
        }
      };
      console.log("EmailJS Payload:", JSON.stringify(emailjsData, null, 2));
      try {
        const response = await axios.post(
          "https://api.emailjs.com/api/v1.0/email/send",
          emailjsData,
          {
            headers: {
              "Content-Type": "application/json"
            }
          }
        );
        console.log("✅ [sendEmailOtp] EmailJS Response:", response.data);
      } catch (emailjsError) {
        console.error("❌ [sendEmailOtp] EmailJS error:", emailjsError.response?.data || emailjsError.message);
        throw new HttpsError("internal", emailjsError.response?.data?.message || emailjsError.message);
      }
      return { success: true, message: "OTP sent successfully" };
    } catch (error) {
      console.error("❌ [sendEmailOtp] General error:", error);
      throw new HttpsError("internal", error.message);
    }
  }
);