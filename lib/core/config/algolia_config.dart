/// Algolia Configuration
///
/// To set up Algolia search:
/// 1. Go to https://www.algolia.com/
/// 2. Create an account and application
/// 3. Get your Application ID and API Keys from the dashboard
/// 4. Update the values below
///
/// For development, use the Search-Only API Key
/// For indexing products, use the Admin API Key

class AlgoliaConfig {
  // 📍 TODO: Replace these with your actual Algolia credentials
  static const String applicationId = 'J3STZQJILE';
  static const String apiKey = 'a9a1ceac68d6ca92d26cdc3a04963213';
  static const String adminApiKey = '0fbd8e39a3b9a48eea6415df03344bfb';
  static const String indexName = 'products';

  /// Verify configuration is complete
  static bool isConfigured() {
    return applicationId.isNotEmpty &&
        apiKey.isNotEmpty &&
        applicationId != 'YOUR_ALGOLIA_APP_ID' &&
        apiKey != 'YOUR_ALGOLIA_API_KEY';
  }

  /// Log configuration status
  static void logStatus() {
    if (!isConfigured()) {
      print(
        '⚠️  [Algolia] Configuration incomplete. '
        'Update AlgoliaConfig with your credentials.',
      );
      return;
    }
    print(
      '✅ [Algolia] Configuration loaded for app: $applicationId',
    );
  }
}

