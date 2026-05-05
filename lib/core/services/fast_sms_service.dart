import 'dart:developer';
import 'package:dio/dio.dart';

class FastSmsService {
  static const String _baseUrl = "https://www.fast2sms.com/dev/bulkV2";
  
  // 1. API Key
  static const String _apiKey = "9gwUiok2dlnEPu40CHLvfZQJ31zWGXBs8A7DcerKbhyRTmNFpMu1etMP7iVhwzRDYc34dpC5Abq9svOK";
  
  // 2. Sender ID (Approved Header)
  static const String _senderId = "SDCART"; 
  
  // 3. DLT Template ID
  static const String _templateId = "1207177485290721004";

  // 4. DLT Entity ID (Principal Entity ID) - Mandatoy for many!
  // TODO: PASTE YOUR DLT PRINCIPAL ENTITY ID HERE
  static const String _entityId = "1201177208523134361"; 

  static final Dio _dio = Dio();

  /// Sends OTP via Fast2SMS DLT Route
  static Future<(bool, String)> sendOtp({
    required String phone,
    required String otp,
  }) async {
    try {
      String cleanPhone = phone.replaceAll("+91", "").trim();
      
      // Exact message string matching your DLT template
      final String fullMessageText = "Dear User, your OTP for Sadhana Cart login is $otp. It is valid for 5 minutes. Do not share this OTP. - Sadhana Cart";

      final Map<String, dynamic> payload = {
        "route": "dlt_manual", // Switched to dlt_manual for more precise control
        "sender_id": _senderId,
        "message": fullMessageText,
        "template_id": _templateId,
        "entity_id": _entityId,
        "numbers": cleanPhone,
      };

      log("Fast2SMS Sending Payload: $payload");

      final response = await _dio.post(
        _baseUrl,
        options: Options(
          validateStatus: (status) => true,
          headers: {
            "Authorization": _apiKey,
            "Content-Type": "application/json",
            "accept": "*/*",
          },
        ),
        data: payload,
      );

      log("Fast2SMS Response Code: ${response.statusCode}");
      log("Fast2SMS Response Body: ${response.data}");

      if (response.statusCode == 200 && (response.data['return'] == true)) {
        log("SMS Sent Successfully");
        return (true, "Success");
      } else {
        log("SMS Failed: ${response.data}");
        String errorMsg = "SMS Failed";
        if (response.data['message'] is List) {
          errorMsg = (response.data['message'] as List).join(", ");
        } else if (response.data['message'] != null) {
          errorMsg = response.data['message'].toString();
        }
        return (false, errorMsg);
      }
    } catch (e) {
      log("Error sending SMS: $e");
      return (false, e.toString());
    }
  }
}
