/// Reads a price someone typed: "1,250.00", "$12.50", or "12,50" from a
/// keyboard whose decimal key is a comma. Null if it isn't a price.
double? parsePrice(String text) {
  var t = text.trim().replaceAll(RegExp(r'[\s$]'), '');
  if (RegExp(r'^\d+,\d{1,2}$').hasMatch(t)) t = t.replaceAll(',', '.');
  final v = double.tryParse(t.replaceAll(',', ''));
  return v != null && v.isFinite && v >= 0 ? v : null;
}
