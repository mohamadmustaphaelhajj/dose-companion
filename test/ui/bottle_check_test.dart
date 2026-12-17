import 'dart:convert';

import 'package:domain/domain.dart';
import 'package:dose_companion/data/local/care_repository.dart';
import 'package:dose_companion/data/local/database.dart';
import 'package:dose_companion/ui/app.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers.dart';

// Fictional medications and labels only.
void main() {
  late AppDatabase db;
  late FakeLabelScanner scanner;

  Future<void> pump(WidgetTester tester, {String? strength = '2.5 mg'}) async {
    tester.platformDispatcher.localesTestValue = const [Locale('en')];
    addTearDown(tester.platformDispatcher.clearAllTestValues);
    db = memoryDb();
    addTearDown(db.close);
    // 2026-12-16 07:30 in Toronto, 30 minutes before the 8:00 dose.
    final clock = TestClock(DateTime.utc(2026, 12, 16, 12, 30));
    final repo = CareRepository(db);
    final patient = await repo.ensurePatient(
      displayName: 'Mom',
      language: 'en',
      timeZone: testZone,
      now: DateTime.utc(2026, 12, 16, 11),
    );
    await repo.addItem(
      NewItem(
        displayName: 'Fictionol',
        strengthText: strength,
        times: const [LocalTime(8, 0)],
      ),
      patient: patient,
      now: DateTime.utc(2026, 12, 16, 11),
    );
    await repo.addItem(
      const NewItem(
        displayName: 'Exemplol',
        strengthText: '50 mg',
        times: [LocalTime(20, 0)],
      ),
      patient: patient,
      now: DateTime.utc(2026, 12, 16, 11),
    );
    await tester.pumpWidget(
      ProviderScope(
        overrides: testOverrides(db, clock, null, null, true, scanner),
        child: const DoseCompanionApp(),
      ),
    );
    await tester.pumpAndSettle();
  }

  Finder checkButton() => find.descendant(
    of: find.ancestor(of: find.text('Fictionol'), matching: find.byType(Card)),
    matching: find.byKey(const Key('checkBottle')),
  );

  Future<void> check(WidgetTester tester) async {
    await tester.ensureVisible(checkButton());
    await tester.tap(checkButton());
    await tester.pumpAndSettle();
  }

  Future<List<Map<String, Object?>>> takes() async => [
    for (final e in await db.select(db.doseEvents).get())
      if (e.type == 'taken')
        {
          'item': e.itemId,
          'verification': jsonDecode(e.verification),
          'evidence': e.evidenceLevel,
        },
  ];

  testWidgets('the right bottle offers "I took it" and notes the check', (
    tester,
  ) async {
    scanner = FakeLabelScanner('FICTIONOL 2.5 MG\nTAKE 1 TABLET DAILY');
    await pump(tester);
    await check(tester);
    expect(find.byKey(const Key('bottleRight')), findsOneWidget);
    expect(find.text('This is Fictionol 2.5 mg.'), findsOneWidget);
    await tester.tap(find.byKey(const Key('dialogConfirm')));
    await tester.pumpAndSettle();
    // 30 minutes early: the usual early-dose question still applies.
    expect(find.text('Take it early?'), findsOneWidget);
    await tester.tap(find.byKey(const Key('dialogConfirm')));
    await tester.pumpAndSettle();
    final recorded = await takes();
    expect(recorded, hasLength(1));
    expect(recorded.single['verification'], {'bottle': 'label_exact'});
    // Taking the pill is still the person's own word.
    expect(recorded.single['evidence'], 'self_reported');
    expect(checkButton(), findsNothing);
    expect(find.textContaining('· Bottle checked'), findsOneWidget);
  });

  testWidgets('another strength of the same medication is flagged', (
    tester,
  ) async {
    scanner = FakeLabelScanner('FICTIONOL 25 MG\nTAKE 1 TABLET DAILY');
    await pump(tester);
    await check(tester);
    expect(find.byKey(const Key('bottleDifferent')), findsOneWidget);
    expect(
      find.text(
        'This label says 25 mg, but Fictionol is saved as 2.5 mg. '
        'It may be a new prescription. Check before taking it.',
      ),
      findsOneWidget,
    );
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    expect(await takes(), isEmpty);
  });

  testWidgets('another of the person\'s medications is named', (tester) async {
    scanner = FakeLabelScanner('EXEMPLOL 50 MG');
    await pump(tester);
    await check(tester);
    expect(find.byKey(const Key('bottleOther')), findsOneWidget);
    expect(
      find.text(
        'This is Exemplol 50 mg, not Fictionol. Find the Fictionol bottle.',
      ),
      findsOneWidget,
    );
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    expect(await takes(), isEmpty);
  });

  testWidgets('an unreadable label offers to try again; cancel does nothing', (
    tester,
  ) async {
    scanner = FakeLabelScanner('blurry ### text');
    await pump(tester);
    await check(tester);
    expect(find.byKey(const Key('bottleUnsure')), findsOneWidget);
    await tester.tap(find.byKey(const Key('dialogConfirm')));
    await tester.pumpAndSettle();
    expect(scanner.reads, 2);
    expect(find.byKey(const Key('bottleUnsure')), findsOneWidget);
    await tester.tap(find.byKey(const Key('dialogCancel')));
    await tester.pumpAndSettle();
    scanner.text = null; // Camera closed without a photo.
    await check(tester);
    expect(find.byType(AlertDialog), findsNothing);
    expect(await takes(), isEmpty);
  });

  testWidgets('no bottle check without a strength to match', (tester) async {
    scanner = FakeLabelScanner('FICTIONOL');
    await pump(tester, strength: null);
    expect(checkButton(), findsNothing);
  });
}
