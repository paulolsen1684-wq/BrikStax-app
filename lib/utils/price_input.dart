/// Reads a price someone typed: "1,250.00", "$12.50", or "12,50" from a
/// keyboard whose decimal key is a comma. Null if it isn't a price.
double? parsePrice(String text) {
  var t = text.trim().replaceAll(RegExp(r'[\s$£€]|^[CA](?=\$)'), '');
  if (RegExp(r'^\d{1,3}(\.\d{3})+,\d{1,2}$').hasMatch(t)) {
    t = t.replaceAll('.', ''); // 1.250,00
  }
  if (RegExp(r'^\d+,\d{1,2}$').hasMatch(t)) t = t.replaceAll(',', '.');
  final v = double.tryParse(t.replaceAll(',', ''));
  return v != null && v.isFinite && v >= 0 ? v : null;
}

/// 50 → "50", 49.99 → "49.99".
String priceText(double v) =>
    v.toStringAsFixed(v == v.roundToDouble() ? 0 : 2);
