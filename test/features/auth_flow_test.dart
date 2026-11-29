import 'package:cake_academy/app/app.dart';
import 'package:cake_academy/app/router/app_router.dart';
import 'package:cake_academy/core/storage/preferences_provider.dart';
import 'package:cake_academy/features/authentication/data/mock_authentication_repository.dart';
import 'package:cake_academy/features/authentication/presentation/auth_providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<ProviderContainer> _pump(WidgetTester tester) async {
  tester.view.physicalSize = const Size(1280, 2400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  SharedPreferences.setMockInitialValues({});
  final prefs = await SharedPreferences.getInstance();
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        authRepositoryProvider.overrideWithValue(
          MockAuthenticationRepository(prefs, latency: Duration.zero),
        ),
      ],
      child: const CakeAcademyApp(),
    ),
  );
  await tester.pumpAndSettle();
  return ProviderScope.containerOf(tester.element(find.byType(CakeAcademyApp)));
}

void main() {
  testWidgets('guest opening the student area is sent to login', (tester) async {
    final c = await _pump(tester);
    c.read(appRouterProvider).go('/student/dashboard');
    await tester.pumpAndSettle();
    expect(find.text('ورود به حساب'), findsOneWidget);
  });

  testWidgets('login validates, then redirects back to the requested page',
      (tester) async {
    final c = await _pump(tester);
    c.read(appRouterProvider).go('/student/dashboard');
    await tester.pumpAndSettle();

    // Empty submit shows Persian validation errors.
    await tester.tap(find.byKey(const Key('login-submit')));
    await tester.pumpAndSettle();
    expect(find.text('شماره موبایل را وارد کنید.'), findsOneWidget);

    // Wrong password shows an error banner.
    await tester.enterText(
        find.byKey(const Key('login-mobile')), MockAuthSeed.studentMobile);
    await tester.enterText(find.byKey(const Key('login-password')), 'wrong-pass');
    await tester.tap(find.byKey(const Key('login-submit')));
    await tester.pumpAndSettle();
    expect(find.text('شماره موبایل یا رمز عبور اشتباه است.'), findsOneWidget);

    // Correct password lands on the originally requested student page.
    await tester.enterText(
        find.byKey(const Key('login-password')), MockAuthSeed.studentPassword);
    await tester.tap(find.byKey(const Key('login-submit')));
    await tester.pumpAndSettle();
    expect(find.text('سلام، هنرجوی عزیز'), findsOneWidget);
  });

  testWidgets('student is bounced from the admin area', (tester) async {
    final c = await _pump(tester);
    await c.read(authControllerProvider.notifier).login(
          mobile: MockAuthSeed.studentMobile,
          password: MockAuthSeed.studentPassword,
        );
    c.read(appRouterProvider).go('/admin/dashboard');
    await tester.pumpAndSettle();
    expect(find.text('سلام، هنرجوی عزیز'), findsOneWidget);
    expect(find.text('داشبورد مدیریت'), findsNothing);
  });
}
