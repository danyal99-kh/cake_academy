import 'package:cake_academy/core/errors/failures.dart';
import 'package:cake_academy/features/authentication/data/mock_authentication_repository.dart';
import 'package:cake_academy/features/authentication/domain/app_user.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<MockAuthenticationRepository> _repo() async {
  SharedPreferences.setMockInitialValues({});
  final prefs = await SharedPreferences.getInstance();
  return MockAuthenticationRepository(prefs, latency: Duration.zero);
}

void main() {
  test('register creates a student, signs in and persists the session', () async {
    final repo = await _repo();
    final user = await repo.register(
      firstName: 'سارا',
      lastName: 'احمدی',
      mobile: '09121112233',
      password: 'Passw0rd!',
    );
    expect(user.role, UserRole.student);
    expect((await repo.restoreSession())?.id, user.id);
  });

  test('duplicate mobile (even with Persian digits) is rejected', () async {
    final repo = await _repo();
    await repo.register(
        firstName: 'الف', lastName: 'ب', mobile: '09121112233', password: 'Passw0rd!');
    expect(
      repo.register(
          firstName: 'ج', lastName: 'د', mobile: '۰۹۱۲۱۱۱۲۲۳۳', password: 'Passw0rd!'),
      throwsA(isA<ConflictFailure>()),
    );
  });

  test('login works with normalized mobile and rejects bad passwords', () async {
    final repo = await _repo();
    await repo.register(
        firstName: 'الف', lastName: 'ب', mobile: '09121112233', password: 'Passw0rd!');
    await repo.logout();
    expect(await repo.restoreSession(), isNull);

    final ok = await repo.login(mobile: '+989121112233', password: 'Passw0rd!');
    expect(ok.mobile, '09121112233');

    expect(
      repo.login(mobile: '09121112233', password: 'wrong'),
      throwsA(isA<UnauthorizedFailure>()),
    );
  });

  test('seeded admin and demo student exist', () async {
    final repo = await _repo();
    final admin = await repo.login(
      mobile: MockAuthSeed.adminMobile,
      password: MockAuthSeed.adminPassword,
    );
    expect(admin.isAdmin, isTrue);
    final student = await repo.login(
      mobile: MockAuthSeed.studentMobile,
      password: MockAuthSeed.studentPassword,
    );
    expect(student.role, UserRole.student);
  });

  test('updateProfile edits fields and blocks another account\'s mobile', () async {
    final repo = await _repo();
    final a = await repo.register(
        firstName: 'الف', lastName: 'ب', mobile: '09121112233', password: 'Passw0rd!');
    await repo.register(
        firstName: 'ج', lastName: 'د', mobile: '09124445566', password: 'Passw0rd!');

    final updated = await repo.updateProfile(
      userId: a.id,
      firstName: 'سارا',
      lastName: 'رضایی',
      mobile: '۰۹۱۲۱۱۱۲۲۳۳',
    );
    expect(updated.firstName, 'سارا');
    expect(updated.mobile, '09121112233');

    expect(
      repo.updateProfile(
        userId: a.id,
        firstName: 'سارا',
        lastName: 'رضایی',
        mobile: '09124445566',
      ),
      throwsA(isA<ConflictFailure>()),
    );
  });
}
