import 'dart:convert';

import 'package:domain/domain.dart';
import 'package:dose_companion/data/local/care_repository.dart';
import 'package:dose_companion/data/local/database.dart';
import 'package:dose_companion/ui/app.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers.dart';

// A fictional vitamin bottle, as the phone's reader would return it.
const _bottle = '''
NATUREX
Vitamin D3
1000 IU
Take 1 softgel daily
90 softgels
''';

void main() {
  late AppDatabase db;
  late FakeLabelScanner scanner;

  Future<void> pump(
    WidgetTester tester, {
    Future<void> Function(CareRepository, LocalPatient)? seed,
  }) async {
    tester.platformDispatcher.localesTestValue = const [Locale('en')];
    addTearDown(tester.platformDispatcher.clearAllTestValues);
    db = memoryDb();
    addTearDown(db.close);
    final repo = CareRepository(db);
    if (seed != null) {
      final patient = await repo.ensurePatient(
        displayName: 'Mom',
        language: 'en',
        timeZone: testZone,
        now: DateTime.utc(2026, 12, 16, 11),
      );
      await seed(repo, patient);
    }
    await tester.pumpWidget(
      ProviderScope(
        overrides: testOverrides(
          db,
          // 2026-12-16 08:00 in Toronto.
          TestClock(DateTime.utc(2026, 12, 16, 13)),
          null,
          null,
          true,
          scanner,
        ),
        child: const DoseCompanionApp(),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> tapKey(WidgetTester tester, String key) async {
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byKey(Key(key)));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(Key(key)));
    await tester.pumpAndSettle();
  }

  Future<void> tapWord(WidgetTester tester, String word) async {
    final chip = find.widgetWithText(FilterChip, word);
    await tester.ensureVisible(chip);
    await tester.pumpAndSettle();
    await tester.tap(chip);
    await tester.pumpAndSettle();
  }

  testWidgets('a vitamin is set up by tapping words on the bottle', (
    tester,
  ) async {
    scanner = FakeLabelScanner(_bottle);
    await pump(tester);
    await tester.tap(find.byKey(const Key('addMedication')));
    await tester.pumpAndSettle();
    await tapKey(tester, 'kind-vitamin');
    expect(find.text('Photograph the bottle'), findsOneWidget);
    await tapKey(tester, 'scanLabel');
    expect(find.byKey(const Key('bottleWords')), findsOneWidget);
    for (final w in ['NATUREX', 'Vitamin', 'D3', '1000 IU', 'softgels']) {
      expect(find.widgetWithText(FilterChip, w), findsOneWidget, reason: w);
    }
    // A vitamin's label never locks its schedule.
    expect(find.byKey(const Key('lockedSchedule')), findsNothing);
    expect(find.byKey(const Key('labelDraft')), findsNothing);

    // Saving without a tapped word asks for one.
    await tester.enterText(find.byKey(const Key('nameField')), '');
    await tapKey(tester, 'saveButton');
    await tester.scrollUntilVisible(
      find.byKey(const Key('wordsError')),
      -200,
      scrollable: formScrollable(),
    );
    expect(find.text('Tap at least one word on the bottle.'), findsOneWidget);

    await tapWord(tester, 'Vitamin');
    await tapWord(tester, 'D3');
    await tapWord(tester, '1000 IU');
    await tapKey(tester, 'saveButton');

    final row = (await CareRepository(db).itemRows()).values.single;
    expect(row.kind, 'vitamin');
    expect(row.verificationMethod, 'tapped_words');
    expect(jsonDecode(row.verificationParams), {
      'tokens': ['Vitamin', 'D3', '1000 IU'],
    });
    final schedule = (await CareRepository(
      db,
    ).plannedItems()).single.versions.single;
    expect(schedule.lockedPattern, isFalse);
  });

  testWidgets('tapping fills an empty name; a typed name stays', (
    tester,
  ) async {
    scanner = FakeLabelScanner(_bottle);
    await pump(tester);
    await tester.tap(find.byKey(const Key('addMedication')));
    await tester.pumpAndSettle();
    await tapKey(tester, 'kind-vitamin');
    await tapKey(tester, 'scanLabel');
    await tapWord(tester, 'Vitamin');
    await tapWord(tester, 'D3');
    String name() => tester
        .widget<TextField>(
          find.descendant(
            of: find.byKey(const Key('nameField')),
            matching: find.byType(TextField),
          ),
        )
        .controller!
        .text;
    expect(name(), 'Vitamin D3');
    await tester.enterText(find.byKey(const Key('nameField')), 'Mom’s D');
    await tapWord(tester, '1000 IU');
    expect(name(), 'Mom’s D');
  });

  Future<void> seedVitamin(CareRepository repo, LocalPatient patient) =>
      repo.addItem(
        const NewItem(
          displayName: 'Vitamin D3',
          kind: 'vitamin',
          times: [LocalTime(9, 0)],
          tokens: ['Vitamin', 'D3', '1000 IU'],
        ),
        patient: patient,
        now: DateTime.utc(2026, 12, 16, 11),
      );

  Finder checkFor(String name) => find.descendant(
    of: find.ancestor(of: find.text(name), matching: find.byType(Card)),
    matching: find.byKey(const Key('checkBottle')),
  );

  testWidgets('the vitamin bottle check uses the tapped words', (tester) async {
    scanner = FakeLabelScanner('VITAMIN D3 1000IU softgels');
    await pump(tester, seed: seedVitamin);
    await tester.ensureVisible(checkFor('Vitamin D3'));
    await tester.tap(checkFor('Vitamin D3'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('bottleRight')), findsOneWidget);
    expect(find.text('This is Vitamin D3.'), findsOneWidget);
    await tester.tap(find.byKey(const Key('dialogCancel')));
    await tester.pumpAndSettle();

    // A stronger bottle of the same vitamin is not this one.
    scanner.text = 'VITAMIN D3 10000 IU';
    await tester.tap(checkFor('Vitamin D3'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('bottleUnsure')), findsOneWidget);
  });

  testWidgets('a vitamin bottle shown for a prescription is named', (
    tester,
  ) async {
    scanner = FakeLabelScanner('VITAMIN D3 1000 IU');
    await pump(
      tester,
      seed: (repo, patient) async {
        await seedVitamin(repo, patient);
        await repo.addItem(
          const NewItem(
            displayName: 'Fictionol',
            strengthText: '2.5 mg',
            times: [LocalTime(8, 0)],
          ),
          patient: patient,
          now: DateTime.utc(2026, 12, 16, 11),
        );
      },
    );
    await tester.ensureVisible(checkFor('Fictionol'));
    await tester.tap(checkFor('Fictionol'));
    await tester.pumpAndSettle();
    expect(
      find.text(
        'This is Vitamin D3, not Fictionol. Find the Fictionol bottle.',
      ),
      findsOneWidget,
    );
  });
}
