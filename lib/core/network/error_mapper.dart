import 'dart:async';

import 'package:dio/dio.dart';

import '../errors/failures.dart';

/// Converts transport/HTTP errors to domain failures (Persian messages).
///
/// Error body contract: `{ "code": "...", "detail": "پیام فارسی", ... }`
/// 409 + code `duplicate_enrollment` carries `enrollment_id`;
/// 409 + code `capacity_full` means the session has no free seat.
AppFailure mapDioException(DioException e) {
  if (e.type == DioExceptionType.cancel) {
    return const UnknownFailure('درخواست لغو شد.');
  }
  const transportErrors = {
    DioExceptionType.connectionTimeout,
    DioExceptionType.sendTimeout,
    DioExceptionType.receiveTimeout,
    DioExceptionType.connectionError,
    DioExceptionType.badCertificate,
  };
  // `transformTimeout` only exists in newer dio versions, so match by name.
  if (transportErrors.contains(e.type) || e.type.name == 'transformTimeout') {
    return const NetworkFailure();
  }

  final res = e.response;
  if (res == null) return const NetworkFailure();

  final data = res.data;
  final code = data is Map ? data['code'] as String? : null;
  final detail = data is Map ? data['detail'] as String? : null;
  final status = res.statusCode ?? 0;

  switch (status) {
    case 401:
      return detail == null ? const UnauthorizedFailure() : UnauthorizedFailure(detail);
    case 403:
      return detail == null ? const ForbiddenFailure() : ForbiddenFailure(detail);
    case 404:
      return detail == null ? const NotFoundFailure() : NotFoundFailure(detail);
    case 409:
      if (code == 'duplicate_enrollment') {
        final id = data is Map ? (data['enrollment_id']?.toString() ?? '') : '';
        return detail == null
            ? DuplicateEnrollmentFailure(id)
            : DuplicateEnrollmentFailure(id, detail);
      }
      if (code == 'capacity_full') {
        return detail == null ? const CapacityFailure() : CapacityFailure(detail);
      }
      return ConflictFailure(detail ?? 'درخواست شما با وضعیت فعلی سیستم تعارض دارد.');
    case 400:
    case 422:
      return ValidationFailure(detail ?? 'اطلاعات واردشده معتبر نیست. لطفاً مقادیر را بررسی و دوباره تلاش کنید.');
    case 413:
      return ValidationFailure(detail ?? 'حجم فایل بیشتر از حد مجاز است. لطفاً تصویر کوچکتری انتخاب کنید.');
    case 415:
      return ValidationFailure(detail ?? 'نوع فایل مجاز نیست. فقط فایل‌های JPG، PNG یا WebP قابل بارگذاری هستند.');
    case 429:
      return const UnknownFailure('تعداد درخواست‌ها در مدت کوتاه زیاد بوده است. لطفاً کمی صبر کنید و دوباره تلاش کنید.');
  }
  if (status >= 500) {
    return const UnknownFailure('متأسفانه سایت در این لحظه با مشکل فنی مواجه است. لطفاً کمی بعد دوباره تلاش کنید.');
  }
  return const UnknownFailure();
}

/// Runs an API call and guarantees only [AppFailure]s escape.
Future<T> guardApi<T>(Future<T> Function() body) async {
  try {
    return await body();
  } on DioException catch (e) {
    throw mapDioException(e);
  } on AppFailure {
    rethrow;
  } on TypeError {
    throw const UnknownFailure('پاسخ دریافت شده از سرور نامعتبر است. لطفاً دوباره تلاش کنید.');
  } on FormatException {
    throw const UnknownFailure('پاسخ دریافت شده از سرور نامعتبر است. لطفاً دوباره تلاش کنید.');
  } on TimeoutException {
    throw const NetworkFailure();
  }
}
