/// Gregorian -> Jalali (Shamsi) conversion, no external package.
class Jalali {
  const Jalali(this.year, this.month, this.day);

  final int year;
  final int month;
  final int day;

  static const monthNames = [
    'فروردین', 'اردیبهشت', 'خرداد', 'تیر', 'مرداد', 'شهریور',
    'مهر', 'آبان', 'آذر', 'دی', 'بهمن', 'اسفند',
  ];

  /// Index = DateTime.weekday - 1 (Monday first).
  static const weekdayNames = [
    'دوشنبه', 'سه‌شنبه', 'چهارشنبه', 'پنجشنبه', 'جمعه', 'شنبه', 'یکشنبه',
  ];

  factory Jalali.fromDateTime(DateTime date) {
    const gdm = [0, 31, 59, 90, 120, 151, 181, 212, 243, 273, 304, 334];
    final gy = date.year - 1600;
    final gm = date.month;
    final gy2 = gm > 2 ? gy + 1 : gy;
    var days = 365 * gy +
        ((gy2 + 3) ~/ 4) -
        ((gy2 + 99) ~/ 100) +
        ((gy2 + 399) ~/ 400) -
        80 +
        date.day +
        gdm[gm - 1];
    var jy = 979 + 33 * (days ~/ 12053);
    days %= 12053;
    jy += 4 * (days ~/ 1461);
    days %= 1461;
    if (days > 365) {
      jy += (days - 1) ~/ 365;
      days = (days - 1) % 365;
    }
    final jm = days < 186 ? 1 + days ~/ 31 : 7 + (days - 186) ~/ 30;
    final jd = 1 + (days < 186 ? days % 31 : (days - 186) % 30);
    return Jalali(jy, jm, jd);
  }

  /// Jalali -> Gregorian date (midnight, local).
  static DateTime toDateTime(int jy, int jm, int jd) {
    final y = jy + 1595;
    var days = -355668 +
        (365 * y) +
        ((y ~/ 33) * 8) +
        (((y % 33) + 3) ~/ 4) +
        jd +
        (jm < 7 ? (jm - 1) * 31 : ((jm - 7) * 30) + 186);
    var gy = 400 * (days ~/ 146097);
    days %= 146097;
    if (days > 36524) {
      days -= 1;
      gy += 100 * (days ~/ 36524);
      days %= 36524;
      if (days >= 365) days += 1;
    }
    gy += 4 * (days ~/ 1461);
    days %= 1461;
    if (days > 365) {
      gy += (days - 1) ~/ 365;
      days = (days - 1) % 365;
    }
    var gd = days + 1;
    final leap = (gy % 4 == 0 && gy % 100 != 0) || gy % 400 == 0;
    final months = [0, 31, leap ? 29 : 28, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31];
    var gm = 0;
    while (gm < 13) {
      final v = months[gm];
      if (gd <= v) break;
      gd -= v;
      gm++;
    }
    return DateTime(gy, gm, gd);
  }

  static int daysInMonth(int year, int month) {
    if (month <= 6) return 31;
    if (month <= 11) return 30;
    final d = toDateTime(year, 12, 30);
    return Jalali.fromDateTime(d) == Jalali(year, 12, 30) ? 30 : 29;
  }

  String get monthName => monthNames[month - 1];

  /// "14 آذر 1405" (Latin digits)
  String format() => '$day $monthName $year';

  @override
  bool operator ==(Object other) =>
      other is Jalali &&
      other.year == year &&
      other.month == month &&
      other.day == day;

  @override
  int get hashCode => Object.hash(year, month, day);

  @override
  String toString() => '$year/$month/$day';
}

class DateFormatters {
  DateFormatters._();

  static String date(DateTime d) => Jalali.fromDateTime(d.toLocal()).format();

  static String weekday(DateTime d) => Jalali.weekdayNames[d.toLocal().weekday - 1];

  static String time(DateTime d) {
    final l = d.toLocal();
    return '${l.hour.toString().padLeft(2, '0')}:${l.minute.toString().padLeft(2, '0')}';
  }

  /// "شنبه 14 آذر 1405"
  static String weekdayDate(DateTime d) => '${weekday(d)} ${date(d)}';

  /// "14 آذر 1405 ساعت 10:00"
  static String dateTime(DateTime d) => '${date(d)} ساعت ${time(d)}';
}
