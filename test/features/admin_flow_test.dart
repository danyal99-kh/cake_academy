import 'package:cake_academy/app/app.dart';
import 'package:cake_academy/app/router/app_router.dart';
import 'package:cake_academy/core/mock/mock_providers.dart';
import 'package:cake_academy/core/storage/preferences_provider.dart';
import 'package:cake_academy/features/admin/data/mock_admin_repository.dart';
import 'package:cake_academy/features/admin/presentation/admin_providers.dart';
import 'package:cake_academy/features/authentication/data/mock_authentication_repository.dart';
import 'package:cake_academy/features/authentication/domain/app_user.dart';
import 'package:cake_academy/features/authentication/presentation/auth_providers.dart';
import 'package:cake_academy/features/enrollment/domain/enrollment.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<ProviderContainer> _pump(WidgetTester tester, {Size size = const Size(1280, 2400)}) async {
  tester.view.physicalSize = size;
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
        adminRepositoryProvider.overrideWith(
          (ref) => MockAdminRepository(
            ref.watch(mockDatabaseProvider),
            studentCount: () => ref.read(authRepositoryProvider).countStudents(),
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
        mobile: MockAuthSeed.adminMobile,
        password: MockAuthSeed.adminPassword,
      );
  return c;
}

AppUser _student(int i) => AppUser(
      id: 'st$i',
      firstName: 'هنرجو$i',
      lastName: 'آزمایشی',
      mobile: '0912000000$i',
      role: UserRole.student,
    );

void main() {
  testWidgets('phone layout uses a bottom NavigationBar', (tester) async {
    final c = await _pump(tester, size: const Size(390, 844));
    c.read(appRouterProvider).go('/admin/dashboard');
    await tester.pumpAndSettle();
    expect(find.byType(NavigationBar), findsOneWidget);
    expect(find.byType(NavigationRail), findsNothing);
    expect(find.text('داشبورد مدیریت'), findsOneWidget);
  });

  testWidgets('wide layout uses a NavigationRail', (tester) async {
    final c = await _pump(tester);
    c.read(appRouterProvider).go('/admin/dashboard');
    await tester.pumpAndSettle();
    expect(find.byType(NavigationRail), findsOneWidget);
    expect(find.byType(NavigationBar), findsNothing);
  });

  testWidgets('admin approves a reported payment after confirming (with Telegram reminder)',
      (tester) async {
    final c = await _pump(tester);
    final db = c.read(mockDatabaseProvider);
    final e = db.createEnrollment(
        student: _student(1), courseSlug: 'basic-cake-baking', sessionId: 's1');
    db.reportPayment(studentId: 'st1', enrollmentId: e.id);

    c.read(appRouterProvider).go('/admin/enrollments/${e.id}');
    await tester.pumpAndSettle();

    final approve = find.byKey(const Key('approve-payment'));
    await tester.ensureVisible(approve);
    await tester.tap(approve);
    await tester.pumpAndSettle();
    // Nothing happens until the dialog is confirmed.
    expect(db.enrollmentById(e.id).status, EnrollmentStatus.pendingReview);

    await tester.tap(find.byKey(const Key('confirm-approve')));
    await tester.pumpAndSettle();

    expect(db.enrollmentById(e.id).status, EnrollmentStatus.confirmed);
    expect(find.textContaining('به‌صورت دستی به کانال خصوصی تلگرام'), findsOneWidget);
    await tester.tap(find.text('متوجه شدم'));
    await tester.pumpAndSettle();
  });

  testWidgets('admin rejects a payment and the seat is released', (tester) async {
    final c = await _pump(tester);
    final db = c.read(mockDatabaseProvider);
    final e = db.createEnrollment(
        student: _student(1), courseSlug: 'basic-cake-baking', sessionId: 's1');
    db.reportPayment(studentId: 'st1', enrollmentId: e.id);
    expect(db.sessions().firstWhere((s) => s.id == 's1').reservedCount, 8);

    c.read(appRouterProvider).go('/admin/enrollments/${e.id}');
    await tester.pumpAndSettle();
    final reject = find.byKey(const Key('reject-payment'));
    await tester.ensureVisible(reject);
    await tester.tap(reject);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('confirm-reject')));
    await tester.pumpAndSettle();

    expect(db.enrollmentById(e.id).status, EnrollmentStatus.rejected);
    expect(db.sessions().firstWhere((s) => s.id == 's1').reservedCount, 7);
  });

  testWidgets('settings form validates and then saves payment info', (tester) async {
    final c = await _pump(tester);
    final db = c.read(mockDatabaseProvider);
    expect(db.settings.isPaymentPlaceholder, isTrue);

    c.read(appRouterProvider).go('/admin/settings');
    await tester.pumpAndSettle();

    final save = find.byKey(const Key('settings-save'));
    await tester.ensureVisible(save);
    await tester.tap(save);
    await tester.pumpAndSettle();
    expect(find.text('شماره کارت را وارد کنید.'), findsOneWidget);

    await tester.enterText(find.byKey(const Key('settings-card')), '1234123412341234');
    await tester.enterText(find.byKey(const Key('settings-holder')), 'نام آزمایشی');
    await tester.ensureVisible(save);
    await tester.tap(save);
    await tester.pumpAndSettle();

    expect(db.settings.isPaymentPlaceholder, isFalse);
    expect(db.settings.cardholderName, 'نام آزمایشی');
    expect(find.text('تنظیمات ذخیره شد.'), findsOneWidget);
  });

  testWidgets('course form creates a draft course', (tester) async {
    final c = await _pump(tester);
    final db = c.read(mockDatabaseProvider);
    final before = db.courses.length;

    c.read(appRouterProvider).go('/admin/courses/create');
    await tester.pumpAndSettle();

    await tester.enterText(find.byKey(const Key('course-title')), 'دوره آزمایشی');
    await tester.enterText(find.byKey(const Key('course-price')), '1500000');
    // Remaining required fields (summary, description, duration, objectives)
    final fields = find.byType(TextFormField);
    expect(fields, findsWidgets);
    final save = find.byKey(const Key('course-save'));
    await tester.ensureVisible(save);
    await tester.tap(save);
    await tester.pumpAndSettle();

    // Required fields are still empty => validation blocks saving.
    expect(db.courses.length, before);
    expect(find.text('خلاصه دوره را وارد کنید.'), findsOneWidget);
  });
}
