/// Place the active Razorpay offer id here for quick testing / QA.
/// Set to null or empty to disable.
const String? DEFAULT_RAZORPAY_OFFER_ID = null;

bool isValidRazorpayOfferId(String? id) => id != null && id.trim().isNotEmpty;
