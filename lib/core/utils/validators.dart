import 'formatters.dart';

/// Form validators with Persian messages. Return null when valid.
class Validators {
  Validators._();

  static String? required(String? v, [String field = 'این فیلد']) =>
      (v == null || v.trim().isEmpty) ? '$field را وارد کنید.' : null;

  static String? name(String? v, [String field = 'نام']) {
    final r = required(v, field);
    if (r != null) return r;
    if (v!.trim().length < 2) return '$field باید حداقل ۲ حرف باشد.';
    return null;
  }

  static String? mobile(String? v) {
    final r = required(v, 'شماره موبایل');
    if (r != null) return r;
    if (!Formatters.isValidIranMobile(v!)) {
      return 'شماره موبایل معتبر نیست. نمونه: 09123456789';
    }
    return null;
  }

  static String? password(String? v) {
    final r = required(v, 'رمز عبور');
    if (r != null) return r;
    if (v!.length < 8) return 'رمز عبور باید حداقل ۸ کاراکتر باشد.';
    return null;
  }

  static String? Function(String?) confirmPassword(
          String Function() original) =>
      (v) {
        final r = required(v, 'تکرار رمز عبور');
        if (r != null) return r;
        if (v != original()) return 'رمز عبور و تکرار آن یکسان نیستند.';
        return null;
      };

  static String? integer(String? v, String field, {int min = 1}) {
    final r = required(v, field);
    if (r != null) return r;
    final n = Formatters.parseInt(v!);
    if (n == null || n < min) return '$field باید عددی حداقل $min باشد.';
    return null;
  }

  static String? slug(String? v) {
    final r = required(v, 'نشانی (slug)');
    if (r != null) return r;
    if (!RegExp(r'^[a-z0-9]+(?:-[a-z0-9]+)*$').hasMatch(v!.trim())) {
      return 'فقط حروف کوچک انگلیسی، عدد و خط تیره (مثال: my-course).';
    }
    return null;
  }

  static String? cardNumber(String? v) {
    final r = required(v, 'شماره کارت');
    if (r != null) return r;
    final digits = Formatters.toLatinDigits(v!).replaceAll(RegExp(r'\D'), '');
    if (digits.length != 16) return 'شماره کارت باید ۱۶ رقم باشد.';
    return null;
  }

  static String? telegramUsername(String? v) {
    final r = required(v, 'آیدی تلگرام');
    if (r != null) return r;
    if (!RegExp(r'^@?[A-Za-z0-9_]{5,32}$').hasMatch(v!.trim())) {
      return 'آیدی تلگرام معتبر نیست (حداقل ۵ کاراکتر انگلیسی).';
    }
    return null;
  }
}
