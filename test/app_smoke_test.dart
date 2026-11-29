import 'package:cake_academy/app/app.dart';
import 'package:cake_academy/core/storage/preferences_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<void> _pumpApp(WidgetTester tester) async {
  tester.view.physicalSize = const Size(1280, 2400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  SharedPreferences.setMockInitialValues({});
  final prefs = await SharedPreferences.getInstance();
  await tester.pumpWidget(
    ProviderScope(
      overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
      child: const CakeAcademyApp(),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  const headline = 'هنر خلق شیرینی، از یک علاقه تا یک مهارت حرفه‌ای';

  testWidgets('home renders the hero in RTL', (tester) async {
    await _pumpApp(tester);
    expect(find.text(headline), findsOneWidget);
    expect(find.text('مشاهده دوره‌ها'), findsWidgets);
    expect(find.text('آشنایی با آموزشگاه'), findsOneWidget);
    expect(Directionality.of(tester.element(find.text(headline))),
        TextDirection.rtl);
  });

  testWidgets('hero button navigates to the courses page', (tester) async {
    await _pumpApp(tester);
    await tester.tap(find.text('مشاهده دوره‌ها').first);
    await tester.pumpAndSettle();
    expect(find.text('دوره‌های آموزشی'), findsOneWidget);
    expect(find.text('کیک‌پزی از صفر تا صد'), findsWidgets);
  });
}
