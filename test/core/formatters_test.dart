import 'package:cake_academy/core/utils/formatters.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Formatters', () {
    test('toLatinDigits converts Persian and Arabic digits', () {
      expect(Formatters.toLatinDigits('۰۹۱۲۳۴۵۶۷۸۹'), '09123456789');
      expect(Formatters.toLatinDigits('٠١٢٣'), '0123');
    });

    test('groupThousands / toman', () {
      expect(Formatters.groupThousands(0), '0');
      expect(Formatters.groupThousands(999), '999');
      expect(Formatters.groupThousands(1250000), '1,250,000');
      expect(Formatters.toman(4500000), '4,500,000 تومان');
    });

    test('normalizeMobile handles common formats', () {
      expect(Formatters.normalizeMobile('+989123456789'), '09123456789');
      expect(Formatters.normalizeMobile('00989123456789'), '09123456789');
      expect(Formatters.normalizeMobile('9123456789'), '09123456789');
      expect(Formatters.normalizeMobile('۰۹۱۲ ۳۴۵ ۶۷۸۹'), '09123456789');
    });

    test('isValidIranMobile', () {
      expect(Formatters.isValidIranMobile('09123456789'), isTrue);
      expect(Formatters.isValidIranMobile('0812345678'), isFalse);
      expect(Formatters.isValidIranMobile('abc'), isFalse);
    });

    test('cardNumber groups by four', () {
      expect(Formatters.cardNumber('1234567812345678'), '1234 5678 1234 5678');
    });
  });
}
