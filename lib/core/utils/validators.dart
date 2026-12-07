import 'formatters.dart';

/// Form validators with Persian messages. Return null when valid.
/// These messages are written in Sarveh's voice: warm, friendly, clear.
class Validators {
  Validators._();

  static String? required(String? v, [String field = 'این فیلد']) =>
      (v == null || v.trim().isEmpty) ? 'لطفاً $field را وارد کنید.' : null;

  static String? name(String? v, [String field = 'نام']) {
    final r = required(v, field);
    if (r != null) return r;
    if (v!.trim().length < 2) return 'لطفاً $field را کامل بنویسید (حداقل ۲ حرف).';
    return null;
  }

  static String? mobile(String? v) {
    final r = required(v, 'شماره موبایل');
    if (r != null) return r;
    if (!Formatters.isValidIranMobile(v!)) {
      return 'شماره موبایل صحیح نیست. لطفاً عدد صحیح را وارد کنید (مثلاً 09123456789).';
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
    if (n == null || n < min) return 'لطفاً عدد معتبری برای $field وارد کنید (حداقل $min).';
    return null;
  }

  static String? slug(String? v) {
    final r = required(v, 'نشانی (slug)');
    if (r != null) return r;
    if (!RegExp(r'^[a-z0-9]+(?:-[a-z0-9]+)*$').hasMatch(v!.trim())) {
      return 'فقط از حروف کوچک انگلیسی، عدد و خط تیره استفاده کنید (مثلاً my-course).';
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
      return 'آیدی تلگرام صحیح نیست. حداقل ۵ کاراکتر انگلیسی وارد کنید.';
    }
    return null;
  }
}
