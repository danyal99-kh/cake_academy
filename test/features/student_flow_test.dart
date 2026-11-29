import 'package:cake_academy/app/app.dart';
import 'package:cake_academy/app/router/app_router.dart';
import 'package:cake_academy/core/mock/mock_providers.dart';
import 'package:cake_academy/core/storage/preferences_provider.dart';
import 'package:cake_academy/features/authentication/data/mock_authentication_repository.dart';
import 'package:cake_academy/features/authentication/presentation/auth_providers.dart';
import 'package:cake_academy/features/enrollment/data/mock_enrollment_repository.dart';
import 'package:cake_academy/features/enrollment/domain/enrollment.dart';
import 'package:cake_academy/features/enrollment/presentation/enrollment_providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<ProviderContainer> _pump(WidgetTester tester) async {
  tester.view.physicalSize = const Size(1280, 2600);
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
        enrollmentRepositoryProvider.overrideWith(
          (ref) => MockEnrollmentRepository(
            ref.watch(mockDatabaseProvider),
            latency: Duration.zero,
          ),
        ),
      ],
      child: const CakeAcademyApp(),
    ),
  );
  await tester.pumpAndSettle();
  final c = ProviderScope.containerOf(tester.element(find.byType(CakeAcademyApp)));
  await c.read(authControllerProvider.notifier).login(
        mobile: MockAuthSeed.studentMobile,
        password: MockAuthSeed.studentPassword,
      );
  return c;
}

// pumpAndSettle would wait forever on the live countdown timer.
Future<void> _pumpFor(WidgetTester t, {int ms = 2000}) async {
  for (var i = 0; i < ms ~/ 100; i++) {
    await t.pump(const Duration(milliseconds: 100));
  }
}

void main() {
  testWidgets('dashboard shows an empty state for a new student', (tester) async {
    final c = await _pump(tester);
    c.read(appRouterProvider).go('/student/dashboard');
    await tester.pumpAndSettle();
    expect(find.text('سلام، هنرجوی عزیز'), findsOneWidget);
    expect(find.text('هنوز در دوره‌ای ثبت‌نام نکرده‌اید'), findsOneWidget);
  });

  testWidgets('enroll -> success page -> report payment => PENDING_REVIEW',
      (tester) async {
    final c = await _pump(tester);
    c.read(appRouterProvider).go('/courses/basic-cake-baking/enroll?session=s1');
    await tester.pumpAndSettle();

    final submit = find.byKey(const Key('enroll-submit'));
    await tester.ensureVisible(submit);
    await tester.tap(submit);
    await _pumpFor(tester);

    expect(find.text('درخواست ثبت‌نام شما با موفقیت ثبت شد'), findsOneWidget);
    final db = c.read(mockDatabaseProvider);
    expect(db.allEnrollments().single.status, EnrollmentStatus.pendingPayment);

    final report = find.byKey(const Key('report-payment'));
    await tester.ensureVisible(report);
    await tester.tap(report);
    await _pumpFor(tester, ms: 500);
    await tester.tap(find.text('بله، ارسال کردم'));
    await _pumpFor(tester);

    expect(db.allEnrollments().single.status, EnrollmentStatus.pendingReview);
    expect(find.text('در انتظار بررسی'), findsWidgets);
  });

  testWidgets('profile edit saves the new name', (tester) async {
    final c = await _pump(tester);
    c.read(appRouterProvider).go('/student/profile');
    await tester.pumpAndSettle();

    await tester.enterText(find.byKey(const Key('profile-first-name')), 'مینا');
    final save = find.byKey(const Key('profile-save'));
    await tester.ensureVisible(save);
    await tester.tap(save);
    await tester.pumpAndSettle();

    expect(c.read(currentUserProvider)?.firstName, 'مینا');
    expect(find.text('پروفایل ذخیره شد.'), findsOneWidget);
  });
}
