import 'dart:convert';
import 'dart:developer';
import 'package:http/http.dart' as http;

class PincodeData {
  final String state;
  final String district;
  final String region;
  final List<String> offices;

  PincodeData({
    required this.state,
    required this.district,
    required this.region,
    required this.offices,
  });

  /// Create from a single PostOffice JSON object
  factory PincodeData.fromPostOfficeJson(
      Map<String, dynamic> firstOffice,
      List<dynamic> allOffices,
      ) {
    return PincodeData(
      state: firstOffice['State']?.toString() ?? '',
      district: firstOffice['District']?.toString() ?? '',
      region: firstOffice['Region']?.toString() ?? '',
      offices: allOffices
          .map((e) => e['Name']?.toString() ?? '')
          .where((name) => name.isNotEmpty)
          .toList(),
    );
  }
}

class PincodeService {
  // Simple in-memory cache to avoid repeated network requests for the same pincode
  static final Map<String, PincodeData> _cache = {};

  /// Clears the in-memory pincode cache. Useful for testing or forcing fresh lookups.
  static void clearCache() {
    _cache.clear();
    log('PincodeService: cache cleared');
  }

  /// Fetch state, district, and region data from Indian postal API
  static Future<PincodeData?> fetchPincodeDetails(String pincode) async {
    if (pincode.isEmpty || pincode.length != 6) {
      log('PincodeService: Invalid pincode format');
      return null;
    }

    // Return cached result if present
    final cached = _cache[pincode];
    if (cached != null) {
      log('PincodeService: returning cached data for pincode $pincode');
      return cached;
    }

    try {
      // NOTE: use /pincode/ endpoint for lookup by PIN
      final uri = Uri.parse('https://api.postalpincode.in/pincode/$pincode');
      final response = await http
          .get(uri)
          .timeout(const Duration(seconds: 8));

      log('PincodeService: HTTP ${response.statusCode} for $uri');
      log('PincodeService: response body: ${response.body}');

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data is List && data.isNotEmpty) {
          final postalData = data[0] as Map<String, dynamic>;
          final status = (postalData['Status'] ?? '').toString();

          if (status.toLowerCase() == 'success') {
            final offices = postalData['PostOffice'] as List<dynamic>?;
            if (offices != null && offices.isNotEmpty) {
              final firstOffice = offices.first as Map<String, dynamic>;
              final pincodeData =
              PincodeData.fromPostOfficeJson(firstOffice, offices);

              _cache[pincode] = pincodeData;
              log('PincodeService: Successfully fetched data for pincode $pincode');
              return pincodeData;
            } else {
              log(
                'PincodeService: Status=Success but PostOffice list is empty for pincode $pincode',
              );
            }
          } else {
            final message =
                postalData['Message']?.toString() ?? 'No message';
            log(
              'PincodeService: Postal API returned status=$status message=$message for pincode $pincode',
            );
          }
        } else {
          log(
            'PincodeService: Unexpected response format for pincode $pincode: ${response.body}',
          );
        }
      } else {
        log(
          'PincodeService: HTTP error ${response.statusCode} for pincode $pincode',
        );
      }
    } catch (e) {
      log('PincodeService: Error fetching pincode details: $e');
    }
    return null;
  }
}
