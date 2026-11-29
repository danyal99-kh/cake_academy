import 'dart:typed_data';

import '../../../core/errors/failures.dart';

/// Max size AFTER the picker has downscaled/compressed the image.
const int kMaxImageBytes = 5 * 1024 * 1024;

/// Checks the file CONTENT (magic bytes), not the file name. Only JPEG, PNG and
/// WebP are accepted (SVG is rejected on purpose: it can carry scripts).
/// Returns the detected mime type. The server must repeat this check.
String validateImageBytes(Uint8List b) {
  if (b.isEmpty) {
    throw const ValidationFailure('فایل انتخاب‌شده خالی است.');
  }
  if (b.length > kMaxImageBytes) {
    throw const ValidationFailure('حجم تصویر نباید بیشتر از ۵ مگابایت باشد.');
  }
  if (b.length >= 3 && b[0] == 0xFF && b[1] == 0xD8 && b[2] == 0xFF) {
    return 'image/jpeg';
  }
  if (b.length >= 8 &&
      b[0] == 0x89 &&
      b[1] == 0x50 &&
      b[2] == 0x4E &&
      b[3] == 0x47 &&
      b[4] == 0x0D &&
      b[5] == 0x0A &&
      b[6] == 0x1A &&
      b[7] == 0x0A) {
    return 'image/png';
  }
  if (b.length >= 12 &&
      b[0] == 0x52 && b[1] == 0x49 && b[2] == 0x46 && b[3] == 0x46 && // RIFF
      b[8] == 0x57 && b[9] == 0x45 && b[10] == 0x42 && b[11] == 0x50) { // WEBP
    return 'image/webp';
  }
  throw const ValidationFailure('فقط تصویر JPG، PNG یا WebP مجاز است.');
}
