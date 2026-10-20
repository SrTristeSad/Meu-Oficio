/// Validates both numeric CNPJs and the alphanumeric format introduced in 2026.
/// Validation is offline and checks both verifier digits; it does not assert
/// that a company exists or that its registration is active.
class Cnpj {
  Cnpj._();

  static String normalize(String raw) =>
      raw.trim().toUpperCase().replaceAll(RegExp(r'[.\-/\s]'), '');

  static bool isValid(String raw) {
    final text = normalize(raw);
    if (!RegExp(r'^[A-Z0-9]{12}[0-9]{2}$').hasMatch(text)) return false;
    if (text.split('').toSet().length == 1) return false;
    for (var length = 12; length <= 13; length++) {
      var weight = length == 12 ? 5 : 6;
      var sum = 0;
      for (var i = 0; i < length; i++) {
        // ASCII digit 0 = 48, A = 65; A therefore maps to 17.
        sum += (text.codeUnitAt(i) - 48) * weight;
        weight = weight == 2 ? 9 : weight - 1;
      }
      final remainder = sum % 11;
      final digit = remainder < 2 ? 0 : 11 - remainder;
      if (text.codeUnitAt(length) - 48 != digit) return false;
    }
    return true;
  }
}
