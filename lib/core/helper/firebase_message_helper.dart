import 'dart:developer';
import 'package:firebase_messaging/firebase_messaging.dart';

class FirebaseMessageHelper {
  /// Attempts to obtain an FCM token with retries.
  /// Returns the token string or null if unavailable.
  static Future<String?> createFcmToken({int maxRetries = 3}) async {
    int attempt = 0;
    while (attempt < maxRetries) {
      try {
        final token = await FirebaseMessaging.instance.getToken();
        if (token != null && token.isNotEmpty) return token;
        // If token is null/empty, treat as a failure and retry
        log('FCM token is null or empty on attempt ${attempt + 1}');
      } catch (e) {
        log('Failed to get FCM token on attempt ${attempt + 1}: $e');
      }

      attempt++;
      // simple backoff
      await Future.delayed(Duration(milliseconds: 500 * attempt));
    }

    log('Unable to obtain FCM token after $maxRetries attempts. Proceeding without token.');
    return null;
  }
}
