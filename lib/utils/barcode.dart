/// iPhones read a 12-digit US barcode as 13 digits with a 0 in front. Ours
/// are saved the way they are printed, without it.
String printedBarcode(String code) =>
    RegExp(r'^0\d{12}$').hasMatch(code) ? code.substring(1) : code;
