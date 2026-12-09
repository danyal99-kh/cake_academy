/// Domain-level errors surfaced by repositories. UI shows [message] (Persian).
sealed class AppFailure implements Exception {
  const AppFailure(this.message);
  final String message;

  @override
  String toString() => '$runtimeType: $message';
}

class NetworkFailure extends AppFailure {
  const NetworkFailure(
      [super.message =
          'سایت در حالت خاموش قرار دارد لطفا بعد از 15 ثانیه روی دکمه تلاش دوباره کلیک کنید ']);
}

class UnauthorizedFailure extends AppFailure {
  const UnauthorizedFailure(
      [super.message = 'برای ادامه، لطفاً وارد حساب کاربری خود شوید.']);
}

class ForbiddenFailure extends AppFailure {
  const ForbiddenFailure(
      [super.message = 'شما دسترسی لازم برای انجام این عملیات را ندارید.']);
}

class NotFoundFailure extends AppFailure {
  const NotFoundFailure(
      [super.message =
          'درخواستی که می‌خواهید پیدا نشد. ممکن است حذف شده باشد یا�نشانی اشتباه باشد.']);
}

class ValidationFailure extends AppFailure {
  const ValidationFailure(super.message);
}

class ConflictFailure extends AppFailure {
  const ConflictFailure(super.message);
}

class CapacityFailure extends AppFailure {
  const CapacityFailure(
      [super.message =
          'ظرفیت این گروه تکمیل شده است. لطفاً گروه دیگری را انتخاب کنید یا در لحظه دیگری دوباره تلاش کنید.']);
}

class UnknownFailure extends AppFailure {
  const UnknownFailure(
      [super.message = 'متأسفانه یک مشکل پیش آمد. لطفاً دوباره تلاش کنید.']);
}

class DuplicateEnrollmentFailure extends AppFailure {
  const DuplicateEnrollmentFailure(
    this.existingEnrollmentId, [
    super.message =
        'شما قبلاً برای این گروه ثبت‌نام کرده‌اید. اگر می‌خواهید وضعیت ثبت‌نام قبلی خود را ببینید، دکمه «مشاهده ثبت‌نام قبلی» را بزنید.',
  ]);
  final String existingEnrollmentId;
}
