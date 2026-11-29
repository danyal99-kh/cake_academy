class Formatters {
  Formatters._();

  static const String _fa = '۰۱۲۳۴۵۶۷۸۹';
  static const String _ar = '٠١٢٣٤٥٦٧٨٩';

  /// Converts Persian/Arabic-Indic digits to Latin (UI uses Latin digits).
  static String toLatinDigits(String input) {
    final b = StringBuffer();
    for (final rune in input.runes) {
      final c = String.fromCharCode(rune);
      final fi = _fa.indexOf(c);
      final ai = _ar.indexOf(c);
      if (fi >= 0) {
        b.write(fi);
      } else if (ai >= 0) {
        b.write(ai);
      } else {
        b.write(c);
      }
    }
    return b.toString();
  }

  /// "۱,۲۵۰,۰۰۰" -> 1250000 (null if not a number).
  static int? parseInt(String input) => int.tryParse(
      toLatinDigits(input).replaceAll(RegExp(r'[,\s،٬]'), ''));

  /// 1250000 -> "1,250,000"
  static String groupThousands(int value) {
    final s = value.abs().toString();
    final b = StringBuffer();
    for (var i = 0; i < s.length; i++) {
      if (i > 0 && (s.length - i) % 3 == 0) b.write(',');
      b.write(s[i]);
    }
    return value < 0 ? '-${b.toString()}' : b.toString();
  }

  /// Prices are stored in Toman. 1250000 -> "1,250,000 تومان"
  static String toman(int value) => '${groupThousands(value)} تومان';

  /// Normalizes Iranian mobile input to 09xxxxxxxxx.
  static String normalizeMobile(String input) {
    var d = toLatinDigits(input).replaceAll(RegExp(r'[\s\-()]'), '');
    if (d.startsWith('+98')) {
      d = '0${d.substring(3)}';
    } else if (d.startsWith('0098')) {
      d = '0${d.substring(4)}';
    } else if (d.startsWith('98') && d.length == 12) {
      d = '0${d.substring(2)}';
    } else if (d.length == 10 && d.startsWith('9')) {
      d = '0$d';
    }
    return d;
  }

  static bool isValidIranMobile(String input) =>
      RegExp(r'^09\d{9}$').hasMatch(normalizeMobile(input));

  /// "1234567812345678" -> "1234 5678 1234 5678"
  static String cardNumber(String input) {
    final digits = toLatinDigits(input).replaceAll(RegExp(r'\D'), '');
    final b = StringBuffer();
    for (var i = 0; i < digits.length; i++) {
      if (i > 0 && i % 4 == 0) b.write(' ');
      b.write(digits[i]);
    }
    return b.toString();
  }
}
