import 'package:cake_academy/core/utils/jalali.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('Gregorian to Jalali known dates', () {
    expect(Jalali.fromDateTime(DateTime(2000, 1, 1)), const Jalali(1378, 10, 11));
    expect(Jalali.fromDateTime(DateTime(2025, 3, 21)), const Jalali(1404, 1, 1));
  });

  test('format uses Latin digits and Persian month', () {
    expect(const Jalali(1404, 1, 1).format(), '1 فروردین 1404');
  });

  test('weekday names', () {
    // 2025-03-21 was a Friday.
    expect(DateFormatters.weekday(DateTime(2025, 3, 21)), 'جمعه');
  });

  test('Jalali -> Gregorian round trip over many dates', () {
    var d = DateTime(2019, 1, 1);
    while (d.year < 2032) {
      final j = Jalali.fromDateTime(d);
      final back = Jalali.toDateTime(j.year, j.month, j.day);
      expect(back, DateTime(d.year, d.month, d.day), reason: '$d -> $j');
      d = d.add(const Duration(days: 11));
    }
    expect(Jalali.toDateTime(1404, 1, 1), DateTime(2025, 3, 21));
  });

  test('daysInMonth handles leap Esfand', () {
    expect(Jalali.daysInMonth(1404, 1), 31);
    expect(Jalali.daysInMonth(1404, 7), 30);
    expect(Jalali.daysInMonth(1403, 12), 30); // leap
    expect(Jalali.daysInMonth(1404, 12), 29);
  });
}
