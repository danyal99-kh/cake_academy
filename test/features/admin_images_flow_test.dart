import 'dart:convert';
import 'dart:typed_data';

import 'package:cake_academy/app/app.dart';
import 'package:cake_academy/app/router/app_router.dart';
import 'package:cake_academy/core/media/uploaded_images.dart';
import 'package:cake_academy/core/mock/mock_providers.dart';
import 'package:cake_academy/core/storage/preferences_provider.dart';
import 'package:cake_academy/features/admin/data/mock_admin_repository.dart';
import 'package:cake_academy/features/admin/presentation/admin_providers.dart';
import 'package:cake_academy/features/authentication/data/mock_authentication_repository.dart';
import 'package:cake_academy/features/authentication/presentation/auth_providers.dart';
import 'package:cake_academy/features/media/data/mock_image_upload_repository.dart';
import 'package:cake_academy/features/media/presentation/image_picker_service.dart';
import 'package:cake_academy/features/media/presentation/media_providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

// A valid 1x1 PNG.
final _png = base64Decode(
    'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwADhgGAWjR9awAAAABJRU5ErkJggg==');

class FakePicker implements ImagePickerService {
  FakePicker(this.images);
  final List<PickedImage> images;
  int calls = 0;

  @override
  Future<PickedImage?> pickOne() async {
    calls++;
    return images.isEmpty ? null : images.first;
  }

  @override
  Future<List<PickedImage>> pickMany() async {
    calls++;
    return images;
  }
}

Future<ProviderContainer> _pump(WidgetTester tester, FakePicker picker) async {
  tester.view.physicalSize = const Size(1280, 3200);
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
        imagePickerServiceProvider.overrideWithValue(picker),
        imageUploadRepositoryProvider.overrideWithValue(
          MockImageUploadRepository(prefs, latency: Duration.zero),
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

Future<void> _tap(WidgetTester tester, Finder f) async {
  await tester.ensureVisible(f);
  await tester.tap(f);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('course cover is chosen from the gallery and saved with the course',
      (tester) async {
    final picker = FakePicker([PickedImage(Uint8List.fromList(_png), 'cover.png')]);
    final c = await _pump(tester, picker);
    final db = c.read(mockDatabaseProvider);
    final before = db.courses.length;

    c.read(appRouterProvider).go('/admin/courses/create');
    await tester.pumpAndSettle();

    // Saving without a cover is blocked with a Persian message.
    await tester.enterText(find.byKey(const Key('course-title')), 'دوره با تصویر');
    await _tap(tester, find.byKey(const Key('course-save')));
    expect(find.text('تصویر کاور دوره را از گالری انتخاب کنید.'), findsOneWidget);
    expect(db.courses.length, before);

    // Pick the cover (the gallery is opened through the picker service).
    await _tap(tester, find.byKey(const Key('cover-pick')));
    expect(picker.calls, 1);
    expect(find.text('تغییر تصویر از گالری'), findsOneWidget);
    expect(
      find.byWidgetPredicate((w) => w is Image && w.image is MemoryImage),
      findsWidgets,
    );

    // Add one extra gallery image too.
    await _tap(tester, find.byKey(const Key('gallery-pick')));
    expect(find.text('1 از 8 تصویر'), findsOneWidget);

    await tester.enterText(find.byKey(const Key('course-summary')), 'خلاصه');
    await tester.enterText(find.byKey(const Key('course-description')), 'توضیحات کامل دوره');
    await tester.enterText(find.byKey(const Key('course-duration')), '4 جلسه');
    await tester.enterText(find.byKey(const Key('course-objectives')), 'هدف اول');
    await tester.enterText(find.byKey(const Key('course-price')), '1500000');
    await _tap(tester, find.byKey(const Key('course-save')));

    expect(db.courses.length, before + 1);
    final created = db.courses.last;
    expect(created.coverImage, startsWith(kMockUploadScheme));
    expect(created.gallery.first, created.coverImage);
    expect(created.gallery.length, 2);
    // The saved image bytes are retrievable.
    final prefs = c.read(sharedPreferencesProvider);
    expect(loadMockImage(prefs, mockUploadId(created.coverImage)!), isNotNull);
  });

  testWidgets('cancelling the gallery changes nothing', (tester) async {
    final picker = FakePicker([]); // user closes the gallery without choosing
    final c = await _pump(tester, picker);
    c.read(appRouterProvider).go('/admin/courses/create');
    await tester.pumpAndSettle();

    await _tap(tester, find.byKey(const Key('cover-pick')));
    expect(picker.calls, 1);
    expect(find.text('انتخاب از گالری'), findsWidgets);
  });

  testWidgets('an invalid file shows a Persian error and is not stored', (tester) async {
    final picker = FakePicker([
      PickedImage(Uint8List.fromList(utf8.encode('<svg></svg>')), 'x.svg'),
    ]);
    final c = await _pump(tester, picker);
    c.read(appRouterProvider).go('/admin/courses/create');
    await tester.pumpAndSettle();

    await _tap(tester, find.byKey(const Key('cover-pick')));
    expect(find.text('فقط تصویر JPG، PNG یا WebP مجاز است.'), findsOneWidget);
    final prefs = c.read(sharedPreferencesProvider);
    expect(prefs.getKeys().where((k) => k.startsWith(kMockImageKeyPrefix)), isEmpty);
  });

  testWidgets('site images are uploaded from settings and shown on the home page',
      (tester) async {
    final picker = FakePicker([PickedImage(Uint8List.fromList(_png), 'hero.png')]);
    final c = await _pump(tester, picker);
    final db = c.read(mockDatabaseProvider);

    c.read(appRouterProvider).go('/admin/settings');
    await tester.pumpAndSettle();

    await _tap(tester, find.byKey(const Key('settings-hero-pick')));
    await tester.enterText(find.byKey(const Key('settings-card')), '1234123412341234');
    await tester.enterText(find.byKey(const Key('settings-holder')), 'نام آزمایشی');
    await _tap(tester, find.byKey(const Key('settings-save')));

    expect(db.settings.heroImage, startsWith(kMockUploadScheme));
    // Untouched images keep their defaults.
    expect(db.settings.aboutImage, isNot(startsWith(kMockUploadScheme)));

    c.read(appRouterProvider).go('/');
    await tester.pumpAndSettle();
    expect(
      find.byWidgetPredicate((w) => w is Image && w.image is MemoryImage),
      findsWidgets,
    );
  });
}
