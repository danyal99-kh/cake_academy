/// Domain-level errors surfaced by repositories. UI shows [message] (Persian).
sealed class AppFailure implements Exception {
  const AppFailure(this.message);
  final String message;

  @override
  String toString() => '$runtimeType: $message';
}

class NetworkFailure extends AppFailure {
  const NetworkFailure(
      [super.message = 'ارتباط با سرور برقرار نشد. دوباره تلاش کنید.']);
}

class UnauthorizedFailure extends AppFailure {
  const UnauthorizedFailure(
      [super.message = 'برای ادامه باید وارد حساب کاربری شوید.']);
}

class ForbiddenFailure extends AppFailure {
  const ForbiddenFailure([super.message = 'شما به این بخش دسترسی ندارید.']);
}

class NotFoundFailure extends AppFailure {
  const NotFoundFailure([super.message = 'موردی پیدا نشد.']);
}

class ValidationFailure extends AppFailure {
  const ValidationFailure(super.message);
}

class ConflictFailure extends AppFailure {
  const ConflictFailure(super.message);
}

class CapacityFailure extends AppFailure {
  const CapacityFailure([super.message = 'ظرفیت این دوره تکمیل شده است.']);
}

class UnknownFailure extends AppFailure {
  const UnknownFailure([super.message = 'خطای غیرمنتظره‌ای رخ داد.']);
}

class DuplicateEnrollmentFailure extends AppFailure {
  const DuplicateEnrollmentFailure(
    this.existingEnrollmentId, [
    super.message = 'شما قبلاً برای این گروه ثبت‌نام کرده‌اید.',
  ]);
  final String existingEnrollmentId;
}
