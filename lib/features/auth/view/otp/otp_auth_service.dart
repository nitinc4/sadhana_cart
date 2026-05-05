import 'dart:developer';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:dio/dio.dart';

class OtpAuthService {
  static final FirebaseAuth _auth = FirebaseAuth.instance;
  static final Dio _dio = Dio();

  // 🔥 IMPORTANT: Point to your Cloud Functions URL (Matches Website)
  static const String _functionsBaseUrl = "https://us-central1-sadhana-cart.cloudfunctions.net";

  /// SEND OTP using Cloud Function
  /// This ensures the OTP is stored in Firestore so it can be verified via Cloud Function
  static Future<void> sendOtp({
    required String phone,
    required Function() onCodeSent,
    required Function(String) onError,
  }) async {
    try {
      log("OTP: Sending request to cloud function for $phone");
      final response = await _dio.post(
        "$_functionsBaseUrl/sendOtp",
        data: {"phone": phone},
        options: Options(
          headers: {"Content-Type": "application/json"},
          validateStatus: (status) => true,
        ),
      );

      if (response.statusCode == 200 && response.data['success'] == true) {
        log("OTP: Sent successfully via Cloud Function");
        onCodeSent();
      } else {
        final msg = response.data['message'] ?? "Failed to send OTP";
        log("OTP: Send failed: $msg");
        onError(msg);
      }
    } catch (e) {
      log("OTP sendOtp error: $e");
      onError("Network error: Please try again");
    }
  }

  /// VERIFY OTP using Cloud Function
  /// Returns Firebase User if successful (uses Custom Token to sync UID with Web)
  static Future<User?> verifyOtp(String phone, String otp) async {
    try {
      log("OTP: Verifying $otp for $phone via Cloud Function");
      final response = await _dio.post(
        "$_functionsBaseUrl/verifyOtp",
        data: {
          "phone": phone,
          "otp": otp,
        },
        options: Options(
          headers: {"Content-Type": "application/json"},
          validateStatus: (status) => true,
        ),
      );

      if (response.statusCode == 200 && 
          response.data['success'] == true && 
          response.data['customToken'] != null) {
        
        final String customToken = response.data['customToken'];
        log("OTP: Verified successfully. Attempting sign-in with Custom Token");

        // 🔥 CRITICAL: This ensures the UID matches the one used on the Web
        final UserCredential cred = await _auth.signInWithCustomToken(customToken);
        
        log("OTP: Sign-in successful. UID: ${cred.user?.uid}");
        return cred.user;
      } else {
        final msg = response.data['message'] ?? "Invalid OTP";
        log("OTP: Verification failed: $msg");
        return null;
      }
    } catch (e) {
      log("OTP verifyOtp error: $e");
      return null;
    }
  }
}
