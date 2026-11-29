import 'package:cake_academy/app/router/auth_guard.dart';
import 'package:cake_academy/features/authentication/domain/app_user.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

const _student = AppUser(
    id: '1', firstName: 'الف', lastName: 'ب', mobile: '09120000000', role: UserRole.student);
const _admin = AppUser(
    id: '2', firstName: 'م', lastName: 'د', mobile: '09120000001', role: UserRole.admin);

String? run(AsyncValue<AppUser?> auth, String location) =>
    authRedirect(auth: auth, uri: Uri.parse(location));

void main() {
  test('guests are sent to login with the target preserved', () {
    final r = run(const AsyncData(null), '/courses/basic-cake-baking/enroll?session=s1');
    final uri = Uri.parse(r!);
    expect(uri.path, '/login');
    expect(uri.queryParameters['redirect'],
        '/courses/basic-cake-baking/enroll?session=s1');
  });

  test('public pages stay accessible for guests', () {
    expect(run(const AsyncData(null), '/courses'), isNull);
    expect(run(const AsyncData(null), '/login'), isNull);
  });

  test('student cannot enter admin area; admin cannot enter student area', () {
    expect(run(const AsyncData(_student), '/admin/dashboard'), '/student/dashboard');
    expect(run(const AsyncData(_admin), '/student/dashboard'), '/admin/dashboard');
  });

  test('signed-in users leave login and follow safe redirect', () {
    expect(run(const AsyncData(_student), '/login'), '/student/dashboard');
    expect(run(const AsyncData(_admin), '/login'), '/admin/dashboard');
    expect(run(const AsyncData(_student), '/login?redirect=%2Fcourses%2Fx'), '/courses/x');
  });

  test('unsafe redirect targets are ignored', () {
    expect(safeRedirectTarget('https://evil.com'), isNull);
    expect(safeRedirectTarget('//evil.com'), isNull);
    expect(safeRedirectTarget('/login'), isNull);
    expect(safeRedirectTarget('/courses/a'), '/courses/a');
    expect(run(const AsyncData(_student), '/login?redirect=https%3A%2F%2Fevil.com'),
        '/student/dashboard');
  });

  test('while restoring the session, routes go through /loading', () {
    final r = run(const AsyncLoading<AppUser?>(), '/student/dashboard');
    expect(Uri.parse(r!).path, '/loading');
    expect(run(const AsyncLoading<AppUser?>(), '/loading?from=%2F'), isNull);
    expect(run(const AsyncData(null), '/loading?from=%2Fcourses'), '/courses');
  });
}
