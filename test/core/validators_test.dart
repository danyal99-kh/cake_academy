import 'package:cake_academy/core/utils/validators.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('required', () {
    expect(Validators.required('  ', 'نام'), isNotNull);
    expect(Validators.required('سارا', 'نام'), isNull);
  });

  test('mobile', () {
    expect(Validators.mobile(''), isNotNull);
    expect(Validators.mobile('123'), isNotNull);
    expect(Validators.mobile('09123456789'), isNull);
  });

  test('password min length', () {
    expect(Validators.password('1234567'), isNotNull);
    expect(Validators.password('12345678'), isNull);
  });

  test('confirmPassword', () {
    final v = Validators.confirmPassword(() => 'abcdefgh');
    expect(v('abcdefgx'), isNotNull);
    expect(v('abcdefgh'), isNull);
  });
}
