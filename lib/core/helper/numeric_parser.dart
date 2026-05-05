class NumericParser {
  static double parseDouble(dynamic val, [double defaultValue = 0.0]) {
    if (val == null) return defaultValue;
    if (val is num) return val.toDouble();
    if (val is String) {
      // Remove commas and currency symbols like ₹ before parsing
      final cleaned = val.replaceAll(RegExp(r'[^\d.]'), '');
      return double.tryParse(cleaned) ?? defaultValue;
    }
    return defaultValue;
  }

  static int parseInt(dynamic val, [int defaultValue = 0]) {
    if (val == null) return defaultValue;
    if (val is int) return val;
    if (val is num) return val.toInt();
    if (val is String) {
      final cleaned = val.replaceAll(RegExp(r'[^\d]'), '');
      return int.tryParse(cleaned) ?? defaultValue;
    }
    return defaultValue;
  }
}
