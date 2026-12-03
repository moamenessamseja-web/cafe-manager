/// Money is an integer number of piasters (1 EGP = 100), so sums are exact and never drift like doubles.
library;

/// Formats piasters as `1,500` or `1,500.50` with English digits. Negative values keep a leading minus.
String formatMoney(int piasters) {
  final negative = piasters < 0;
  final abs = piasters.abs();
  final whole = abs ~/ 100;
  final frac = abs % 100;
  final digits = whole.toString();
  final buf = StringBuffer();
  for (var i = 0; i < digits.length; i++) {
    if (i > 0 && (digits.length - i) % 3 == 0) buf.write(',');
    buf.write(digits[i]);
  }
  var out = buf.toString();
  if (frac != 0) out = '$out.${frac.toString().padLeft(2, '0')}';
  return negative ? '-$out' : out;
}

/// Parses what a person types: English or Arabic-Indic digits, `,`/`٬` as thousands, `.`/`٫` as decimal.
/// Returns piasters, or null when the text is not a valid non-negative amount with at most 2 decimals.
int? parseMoney(String input) {
  var s = input.trim();
  if (s.isEmpty) return null;
  final b = StringBuffer();
  for (final r in s.runes) {
    if (r >= 0x0660 && r <= 0x0669) {
      b.writeCharCode(0x30 + (r - 0x0660));
    } else if (r >= 0x06F0 && r <= 0x06F9) {
      b.writeCharCode(0x30 + (r - 0x06F0));
    } else if (r == 0x066B) {
      b.write('.');
    } else if (r == 0x066C || r == 0x2C || r == 0x20) {
      // thousands separators and spaces are ignored
    } else {
      b.writeCharCode(r);
    }
  }
  s = b.toString();
  final m = RegExp(r'^(\d+)(?:\.(\d{1,2}))?$').firstMatch(s);
  if (m == null) return null;
  final whole = int.tryParse(m.group(1)!);
  if (whole == null || whole > 90000000000) return null;
  final fracText = (m.group(2) ?? '').padRight(2, '0');
  return whole * 100 + int.parse(fracText.isEmpty ? '0' : fracText);
}

/// Parses a plain quantity such as `5` or `2.5` (used for shortage items). Null when invalid or not positive.
double? parseQuantity(String input) {
  final cents = parseMoney(input);
  if (cents == null || cents == 0) return null;
  return cents / 100;
}
