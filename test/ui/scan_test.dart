import 'package:dose_companion/data/local/care_repository.dart';
import 'package:dose_companion/data/local/database.dart';
import 'package:domain/domain.dart';
import 'package:dose_companion/ui/app.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers.dart';

// Fictional label text, as the phone's reader would return it.
const _label = '''
PHARMACIE EXEMPLE
Rx 1234567   DIN 02345678
FICTIONOL 2.5 MG TABLET
TAKE 1 TABLET TWICE DAILY
WITH FOOD
''';

void main() {
  late AppDatabase db;
  late FakeLabelScanner scanner;

  Future<void> openAdd(WidgetTester tester, {FakeDinLookup? din}) async {
    tester.platformDispatcher.localesTestValue = const [Locale('en')];
    addTearDown(tester.platformDispatcher.clearAllTestValues);
    db = memoryDb();
    addTearDown(db.close);
    await tester.pumpWidget(
      ProviderScope(
        overrides: testOverrides(
          db,
          TestClock(DateTime.utc(2026, 12, 16, 11)),
          null,
          null,
          true,
          scanner,
          din,
        ),
        child: const DoseCompanionApp(),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('addMedication')));
    await tester.pumpAndSettle();
  }

  Future<void> scan(WidgetTester tester) async {
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.byKey(const Key('scanLabel')),
      -200,
      scrollable: formScrollable(),
    );
    await tester.ensureVisible(find.byKey(const Key('scanLabel')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('scanLabel')));
    await tester.pumpAndSettle();
  }

  String field(WidgetTester tester, String key) => tester
      .widget<TextField>(
        find.descendant(
          of: find.byKey(Key(key)),
          matching: find.byType(TextField),
        ),
      )
      .controller!
      .text;

  testWidgets('a scanned label fills the form for review and is saved', (
    tester,
  ) async {
    scanner = FakeLabelScanner(_label);
    await openAdd(tester);
    await scan(tester);
    expect(field(tester, 'nameField'), 'Fictionol');
    expect(field(tester, 'strengthField'), '2.5 mg');
    expect(find.text('TAKE 1 TABLET TWICE DAILY WITH FOOD'), findsOneWidget);
    expect(find.text('Scan again'), findsOneWidget);
    expect(find.text('Check everything before saving.'), findsOneWidget);
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.byKey(const Key('time-20:00')),
      200,
      scrollable: formScrollable(),
    );
    expect(find.byKey(const Key('time-08:00')), findsOneWidget);
    expect(find.byKey(const Key('time-20:00')), findsOneWidget);
    expect(find.text('TAKE 1 TABLET TWICE DAILY WITH FOOD'), findsOneWidget);

    await tester.tap(find.byKey(const Key('saveButton')));
    await tester.pumpAndSettle();
    final row = (await CareRepository(db).itemRows()).values.single;
    expect(row.displayName, 'Fictionol');
    expect(row.strengthText, '2.5 mg');
    expect(row.directionsText, 'TAKE 1 TABLET TWICE DAILY WITH FOOD');
    expect(row.din, '02345678');
  });

  testWidgets('a photo the phone fails to read says why', (tester) async {
    scanner = FakeLabelScanner()..failure = 'TextRecognizerError: no model';
    await openAdd(tester);
    await scan(tester);
    expect(find.byKey(const Key('readFailure')), findsOneWidget);
    expect(
      find.textContaining('TextRecognizerError: no model'),
      findsOneWidget,
    );
    expect(field(tester, 'nameField'), '');
  });

  testWidgets('only the confirmed fields are kept from a label', (
    tester,
  ) async {
    // Spec 18.1 and Phase 2: no raw label text, names, addresses, Rx
    // numbers or pharmacy details stay on the phone after saving.
    scanner = FakeLabelScanner('''
PHARMACIE EXEMPLE 123 RUE FICTIVE
PATIENT: JANE EXAMPLE
Rx 7654321   DIN 02345678   DR. A. PLACEHOLDER
FICTIONOL 2.5 MG TABLET
TAKE 1 TABLET TWICE DAILY
''');
    await openAdd(tester);
    await scan(tester);
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.byKey(const Key('saveButton')),
      200,
      scrollable: formScrollable(),
    );
    await tester.tap(find.byKey(const Key('saveButton')));
    await tester.pumpAndSettle();
    expect(await CareRepository(db).itemRows(), hasLength(1));

    final stored = StringBuffer();
    final tables = await db
        .customSelect(
          "SELECT name FROM sqlite_master WHERE type = 'table' "
          "AND name NOT LIKE 'sqlite_%'",
        )
        .get();
    for (final t in tables) {
      final name = t.read<String>('name');
      for (final row in await db.customSelect('SELECT * FROM "$name"').get()) {
        stored.writeln(row.data.values.join('|'));
      }
    }
    final everything = stored.toString().toUpperCase();
    expect(everything, contains('FICTIONOL'));
    for (final kept in [
      'PHARMACIE',
      'RUE FICTIVE',
      // "patient" itself is a stored role, so check the name instead.
      'JANE',
      '7654321',
      'PLACEHOLDER',
    ]) {
      expect(everything, isNot(contains(kept)), reason: kept);
    }
  });

  testWidgets('unclear directions leave the times to the person', (
    tester,
  ) async {
    scanner = FakeLabelScanner('Fictionol 10 mg\nTake as directed');
    await openAdd(tester);
    await scan(tester);
    expect(field(tester, 'nameField'), 'Fictionol');
    expect(find.byKey(const Key('scanChooseTimes')), findsOneWidget);
    // The default single time is untouched.
    await tester.scrollUntilVisible(
      find.byKey(const Key('time-08:00')),
      200,
      scrollable: formScrollable(),
    );
    expect(find.byKey(const Key('time-08:00')), findsOneWidget);
    expect(find.byKey(const Key('time-20:00')), findsNothing);
  });

  testWidgets('an as-needed label switches to Only when needed', (
    tester,
  ) async {
    scanner = FakeLabelScanner(
      'Fictiprn 200 mg\nTake 1 tablet every 6 hours as needed',
    );
    await openAdd(tester);
    await scan(tester);
    expect(find.byKey(const Key('addTimeButton')), findsNothing);
    await tester.scrollUntilVisible(
      find.byKey(const Key('labelHours')),
      200,
      scrollable: formScrollable(),
    );
    expect(find.byKey(const Key('labelHours')), findsOneWidget);
  });

  testWidgets('nothing readable says so; cancelling changes nothing', (
    tester,
  ) async {
    scanner = FakeLabelScanner('###');
    await openAdd(tester);
    await scan(tester);
    expect(
      find.text(
        'Couldn’t read this label. Try again in good light, or type it in.',
      ),
      findsOneWidget,
    );
    scanner.text = null;
    await tester.enterText(find.byKey(const Key('nameField')), 'Typed');
    await scan(tester);
    expect(scanner.reads, 2);
    expect(field(tester, 'nameField'), 'Typed');
  });

  /// Picks [hour]:[minute] (24-hour) in the open time picker by typing.
  Future<void> pickTime(WidgetTester tester, int hour, int minute) async {
    await tester.tap(find.byTooltip('Switch to text input mode'));
    await tester.pumpAndSettle();
    final dialog = find.byType(Dialog);
    final fields = find.descendant(
      of: dialog,
      matching: find.byType(TextField),
    );
    final h12 = hour % 12 == 0 ? 12 : hour % 12;
    await tester.enterText(fields.at(0), '$h12');
    await tester.enterText(fields.at(1), minute.toString().padLeft(2, '0'));
    await tester.tap(
      find.descendant(of: dialog, matching: find.text(hour < 12 ? 'AM' : 'PM')),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
  }

  Future<void> showLocked(WidgetTester tester) async {
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.byKey(const Key('lockedSchedule')),
      200,
      scrollable: formScrollable(),
    );
  }

  Future<void> tapTime(WidgetTester tester, String key) async {
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byKey(Key(key)));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(Key(key)));
    await tester.pumpAndSettle();
  }

  testWidgets('a label that says how often locks the number of doses', (
    tester,
  ) async {
    scanner = FakeLabelScanner(_label);
    await openAdd(tester);
    await scan(tester);
    await showLocked(tester);
    expect(find.byKey(const Key('lockedSchedule')), findsOneWidget);
    expect(find.text('Twice a day'), findsOneWidget);
    expect(find.byKey(const Key('addTimeButton')), findsNothing);
    expect(find.byTooltip('Remove 8:00 AM'), findsNothing);
    expect(find.byKey(const Key('repeat-weekly')), findsNothing);

    // Too close for twice a day: refused with the reason.
    await tapTime(tester, 'time-20:00');
    await pickTime(tester, 10, 0);
    expect(
      find.text(
        'Those times are too close together. '
        'Keep at least 6 hours between doses.',
      ),
      findsOneWidget,
    );
    expect(find.byKey(const Key('time-20:00')), findsOneWidget);

    // Moving within the spacing is fine.
    await tapTime(tester, 'time-20:00');
    await pickTime(tester, 18, 30);
    expect(find.byKey(const Key('time-18:30')), findsOneWidget);
    expect(find.byKey(const Key('time-20:00')), findsNothing);

    await tester.tap(find.byKey(const Key('saveButton')));
    await tester.pumpAndSettle();
    final planned = (await CareRepository(db).plannedItems()).single;
    final schedule = planned.versions.single;
    expect(schedule.lockedPattern, isTrue);
    expect(schedule.times.map((t) => '$t'), ['08:00', '18:30']);
  });

  testWidgets('every 8 hours: moving one time moves them all', (tester) async {
    scanner = FakeLabelScanner(
      'Fictimycin 250 mg\nTake 1 capsule every 8 hours',
    );
    await openAdd(tester);
    await scan(tester);
    await showLocked(tester);
    expect(find.text('Every 8 hours'), findsOneWidget);
    for (final t in ['08:00', '16:00', '00:00']) {
      expect(find.byKey(Key('time-$t')), findsOneWidget);
    }
    await tapTime(tester, 'time-08:00');
    await pickTime(tester, 7, 0);
    for (final t in ['07:00', '15:00', '23:00']) {
      expect(find.byKey(Key('time-$t')), findsOneWidget);
    }
    await tester.tap(find.byKey(const Key('saveButton')));
    await tester.pumpAndSettle();
    final schedule = (await CareRepository(
      db,
    ).plannedItems()).single.versions.single;
    expect(schedule.pattern, SchedulePattern.everyNHours);
    expect(schedule.intervalHours, 8);
    expect(schedule.lockedPattern, isTrue);
  });

  testWidgets('the person can drop a misread schedule and choose', (
    tester,
  ) async {
    scanner = FakeLabelScanner(_label);
    await openAdd(tester);
    await scan(tester);
    await showLocked(tester);
    // Lift it clear of the pinned Save bar before tapping.
    await tester.drag(formScrollable(), const Offset(0, -300));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('unlockSchedule')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('lockedSchedule')), findsNothing);
    await tester.ensureVisible(find.byKey(const Key('time-08:00')));
    await tester.pumpAndSettle();
    expect(find.byTooltip('Remove 8:00 AM'), findsOneWidget);
    expect(find.byKey(const Key('addTimeButton')), findsOneWidget);
    await tester.tap(find.byKey(const Key('saveButton')));
    await tester.pumpAndSettle();
    final schedule = (await CareRepository(
      db,
    ).plannedItems()).single.versions.single;
    expect(schedule.lockedPattern, isFalse);
  });

  testWidgets('changing times later keeps the label lock', (tester) async {
    scanner = FakeLabelScanner(_label);
    await openAdd(tester);
    await scan(tester);
    await tester.tap(find.byKey(const Key('saveButton')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('medicationsButton')));
    await tester.pumpAndSettle();
    await tester.tap(
      find.byWidgetPredicate(
        (w) =>
            w.key is ValueKey<String> &&
            (w.key! as ValueKey<String>).value.startsWith('changeTimes-'),
      ),
    );
    await tester.pumpAndSettle();
    await showLocked(tester);
    expect(find.byKey(const Key('unlockSchedule')), findsNothing);
    expect(find.byKey(const Key('addTimeButton')), findsNothing);
    expect(find.byTooltip('Remove 8:00 AM'), findsNothing);
  });

  group('DIN hint', () {
    const product = DinProduct(
      din: '02345678',
      brandName: 'FICTIONOL',
      ingredients: [
        DinIngredient(name: 'FICTIONOLOL', strength: '2.5', unit: 'MG'),
      ],
    );

    testWidgets('a matching DIN is shown and its names saved as aliases', (
      tester,
    ) async {
      scanner = FakeLabelScanner(_label);
      final din = FakeDinLookup({'02345678': product});
      await openAdd(tester, din: din);
      await scan(tester);
      expect(din.asked, ['02345678']);
      expect(
        find.text(
          'Health Canada lists this DIN as Fictionol: fictionolol 2.5 mg.',
        ),
        findsOneWidget,
      );
      expect(find.byKey(const Key('dinMismatch')), findsNothing);
      await tester.tap(find.byKey(const Key('saveButton')));
      await tester.pumpAndSettle();
      final row = (await CareRepository(db).itemRows()).values.single;
      expect(row.aliases, '["Fictionolol"]');
    });

    testWidgets('a strength that disagrees is flagged until corrected', (
      tester,
    ) async {
      scanner = FakeLabelScanner(_label.replaceFirst('2.5 MG', '25 MG'));
      await openAdd(tester, din: FakeDinLookup({'02345678': product}));
      await scan(tester);
      expect(
        find.text(
          'The label says 25 mg, but Health Canada lists 2.5 mg for this DIN. '
          'Please check the strength.',
        ),
        findsOneWidget,
      );
      await tester.scrollUntilVisible(
        find.byKey(const Key('strengthField')),
        200,
        scrollable: formScrollable(),
      );
      await tester.enterText(find.byKey(const Key('strengthField')), '2.5 mg');
      await tester.pumpAndSettle();
      FocusManager.instance.primaryFocus?.unfocus();
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.byKey(const Key('dinFound')),
        -200,
        scrollable: formScrollable(),
      );
      expect(find.byKey(const Key('dinFound')), findsOneWidget);
      expect(find.byKey(const Key('dinMismatch')), findsNothing);
    });

    testWidgets('empty fields are filled; an unknown DIN says nothing', (
      tester,
    ) async {
      scanner = FakeLabelScanner('DIN 02345678\nTake 1 tablet daily');
      await openAdd(tester, din: FakeDinLookup({'02345678': product}));
      await scan(tester);
      await tester.scrollUntilVisible(
        find.byKey(const Key('strengthField')),
        200,
        scrollable: formScrollable(),
      );
      expect(field(tester, 'nameField'), 'Fictionol');
      expect(field(tester, 'strengthField'), '2.5 mg');

      scanner.text = 'DIN 09999999\nTake 1 tablet daily';
      await scan(tester);
      expect(find.byKey(const Key('dinFound')), findsNothing);
      expect(find.byKey(const Key('dinMismatch')), findsNothing);
    });
  });

  group('another side of the label', () {
    Future<void> more(WidgetTester tester) async {
      FocusManager.instance.primaryFocus?.unfocus();
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.byKey(const Key('scanMore')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('scanMore')));
      await tester.pumpAndSettle();
    }

    testWidgets('directions on the back are read with the front', (
      tester,
    ) async {
      scanner = FakeLabelScanner('FICTIONOL 2.5 MG\nDIN 02345678');
      await openAdd(tester);
      await scan(tester);
      expect(find.byKey(const Key('scanChooseTimes')), findsNothing);
      expect(find.text('Read another side (1 read so far)'), findsOneWidget);
      scanner.text = 'TAKE 1 TABLET TWICE DAILY\nWITH FOOD';
      await more(tester);
      expect(field(tester, 'nameField'), 'Fictionol');
      expect(field(tester, 'strengthField'), '2.5 mg');
      expect(find.text('TAKE 1 TABLET TWICE DAILY WITH FOOD'), findsOneWidget);
      expect(find.text('Read another side (2 read so far)'), findsOneWidget);
      await showLocked(tester);
      expect(find.text('Twice a day'), findsOneWidget);
      await tester.tap(find.byKey(const Key('saveButton')));
      await tester.pumpAndSettle();
      final row = (await CareRepository(db).itemRows()).values.single;
      expect(row.din, '02345678');
      expect(row.directionsText, 'TAKE 1 TABLET TWICE DAILY WITH FOOD');
    });

    testWidgets('fields the person changed are kept; four sides at most', (
      tester,
    ) async {
      scanner = FakeLabelScanner(_label);
      await openAdd(tester);
      await scan(tester);
      await tester.enterText(find.byKey(const Key('nameField')), 'Mom’s pill');
      scanner.text = 'FICTIONOL 2.5 MG\nREFILLS: 2';
      await more(tester);
      expect(field(tester, 'nameField'), 'Mom’s pill');
      await more(tester);
      await more(tester);
      expect(find.byKey(const Key('scanMore')), findsNothing);
      expect(scanner.reads, 4);
    });

    testWidgets('a vitamin\'s other side adds words and keeps taps', (
      tester,
    ) async {
      scanner = FakeLabelScanner('Vitamin D3\n1000 IU');
      await openAdd(tester);
      await tester.tap(find.byKey(const Key('kind-vitamin')));
      await tester.pumpAndSettle();
      await scan(tester);
      await tester.tap(find.widgetWithText(FilterChip, 'D3'));
      await tester.pumpAndSettle();
      scanner.text = 'NATUREX softgels';
      await more(tester);
      expect(find.widgetWithText(FilterChip, 'NATUREX'), findsOneWidget);
      final d3 = tester.widget<FilterChip>(
        find.widgetWithText(FilterChip, 'D3'),
      );
      expect(d3.selected, isTrue);
    });
  });

  group('review', () {
    Future<void> tapScanKey(WidgetTester tester, String key) async {
      FocusManager.instance.primaryFocus?.unfocus();
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.byKey(Key(key)));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(Key(key)));
      await tester.pumpAndSettle();
    }

    Finder helper(String text) => find.text(text);

    testWidgets('filled fields say they came from the label until changed', (
      tester,
    ) async {
      scanner = FakeLabelScanner(_label);
      await openAdd(tester);
      await scan(tester);
      expect(helper('Read from the label. Please check it.'), findsNWidgets(2));
      await tester.enterText(find.byKey(const Key('nameField')), 'Other');
      await tester.pumpAndSettle();
      expect(helper('Read from the label. Please check it.'), findsOneWidget);
      expect(find.byKey(const Key('scanMissing')), findsNothing);
    });

    testWidgets('a missing name is pointed out until typed', (tester) async {
      scanner = FakeLabelScanner('2.5 MG\nTAKE 1 TABLET DAILY');
      await openAdd(tester);
      await scan(tester);
      expect(field(tester, 'nameField'), '');
      expect(
        find.text(
          'The name wasn’t found. Type it, or use “Mark it on a photo”.',
        ),
        findsOneWidget,
      );
      await tester.enterText(find.byKey(const Key('nameField')), 'Fictionol');
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('scanMissing')), findsNothing);
    });

    testWidgets('another side that adds nothing says so', (tester) async {
      scanner = FakeLabelScanner(_label);
      await openAdd(tester);
      await scan(tester);
      scanner.text = 'PHARMACIE EXEMPLE';
      await tapScanKey(tester, 'scanMore');
      expect(find.byKey(const Key('sideNoChange')), findsOneWidget);
    });

    testWidgets('another side that adds something stays quiet', (tester) async {
      scanner = FakeLabelScanner('TAKE 1 TABLET DAILY');
      await openAdd(tester);
      await scan(tester);
      scanner.text = 'FICTIONOL 2.5 MG TABLET';
      await tapScanKey(tester, 'scanMore');
      expect(find.byKey(const Key('sideNoChange')), findsNothing);
    });
  });
}
