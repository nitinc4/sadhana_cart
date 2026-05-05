import 'package:cloud_functions/cloud_functions.dart';

/// Helper to centralize Cloud Functions callable usage with explicit region.
/// Import this file and use `functions` to get the region-aware instance.

FirebaseFunctions functions() => FirebaseFunctions.instanceFor(region: 'us-central1');

/// Convenience wrapper to call completeRefund callable from Flutter.
/// Caller must be an authenticated admin (custom claim) because the Cloud Function enforces admin.
Future<HttpsCallableResult> completeRefund({required String userId, required String returnId}) {
  final callable = functions().httpsCallable('completeRefund');
  return callable.call({'userId': userId, 'returnId': returnId});
}

