import 'package:cake_academy/core/utils/password_hasher.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('hash is not plaintext and verifies correctly', () {
    final salt = PasswordHasher.generateSalt();
    final h = PasswordHasher.hash('Secret123', salt);
    expect(h, isNot(contains('Secret123')));
    expect(PasswordHasher.verify('Secret123', salt, h), isTrue);
    expect(PasswordHasher.verify('secret123', salt, h), isFalse);
  });

  test('different salts give different hashes', () {
    final a = PasswordHasher.hash('Secret123', PasswordHasher.generateSalt());
    final b = PasswordHasher.hash('Secret123', PasswordHasher.generateSalt());
    expect(a, isNot(b));
  });
}
