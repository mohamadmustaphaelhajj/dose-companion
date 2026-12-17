import 'package:dose_companion/ui/app.dart';
import 'package:dose_companion/ui/locale.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'helpers.dart';

Future<void> pumpApp(WidgetTester tester) async {
  final db = memoryDb();
  addTearDown(db.close);
  await tester.pumpWidget(
    ProviderScope(
      overrides: testOverrides(db, TestClock(DateTime.utc(2026, 12, 16, 17))),
      child: const DoseCompanionApp(),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> switchTo(WidgetTester tester, String code) async {
  await tester.tap(find.byKey(const Key('languageButton')));
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(Key('locale-$code')));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('starts in English with left-to-right layout', (tester) async {
    tester.platformDispatcher.localesTestValue = const [Locale('en', 'CA')];
    await pumpApp(tester);
    expect(find.text('Today'), findsOneWidget);
    expect(
      Directionality.of(tester.element(find.text('Today'))),
      TextDirection.ltr,
    );
  });

  testWidgets('switches to French immediately', (tester) async {
    tester.platformDispatcher.localesTestValue = const [Locale('en')];
    await pumpApp(tester);
    await switchTo(tester, 'fr');
    expect(find.text('Aujourd’hui'), findsOneWidget);
  });

  testWidgets('switches to Arabic with right-to-left layout', (tester) async {
    tester.platformDispatcher.localesTestValue = const [Locale('en')];
    await pumpApp(tester);
    await switchTo(tester, 'ar');
    expect(find.text('اليوم'), findsOneWidget);
    expect(
      Directionality.of(tester.element(find.text('اليوم'))),
      TextDirection.rtl,
    );
  });

  testWidgets('works at 200% text scale without overflow', (tester) async {
    tester.platformDispatcher.textScaleFactorTestValue = 2.0;
    tester.platformDispatcher.localesTestValue = const [Locale('fr')];
    await pumpApp(tester);
    expect(tester.takeException(), isNull);
    tester.platformDispatcher.clearAllTestValues();
  });

  test('device language picks a supported locale, else English', () {
    expect(initialLocale(const [Locale('ar', 'LB')]), const Locale('ar'));
    expect(
      initialLocale(const [Locale('tr'), Locale('fr', 'CA')]),
      const Locale('fr'),
    );
    expect(initialLocale(const [Locale('de')]), const Locale('en'));
  });

  testWidgets('a chosen language is remembered after restart', (tester) async {
    tester.platformDispatcher.localesTestValue = const [Locale('en')];
    addTearDown(tester.platformDispatcher.clearAllTestValues);
    final db = memoryDb();
    addTearDown(db.close);
    final clock = TestClock(DateTime.utc(2026, 12, 16, 17));
    await tester.pumpWidget(
      ProviderScope(
        overrides: testOverrides(db, clock),
        child: const DoseCompanionApp(),
      ),
    );
    await tester.pumpAndSettle();
    await switchTo(tester, 'ar');

    // A fresh app on the same phone storage.
    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(
      ProviderScope(
        overrides: testOverrides(db, clock),
        child: const DoseCompanionApp(),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('اليوم'), findsOneWidget);
  });
}
