import 'package:dose_companion/data/local/care_repository.dart';
import 'package:dose_companion/data/local/database.dart';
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

  Future<void> openAdd(WidgetTester tester) async {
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
        ),
        child: const DoseCompanionApp(),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('addMedication')));
    await tester.pumpAndSettle();
  }

  Future<void> scan(WidgetTester tester) async {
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
    expect(find.byKey(const Key('time-08:00')), findsOneWidget);
    expect(find.byKey(const Key('time-20:00')), findsOneWidget);
    expect(find.text('TAKE 1 TABLET TWICE DAILY WITH FOOD'), findsOneWidget);
    expect(find.text('Check everything before saving.'), findsOneWidget);
    expect(find.text('Scan again'), findsOneWidget);

    await tester.tap(find.byKey(const Key('saveButton')));
    await tester.pumpAndSettle();
    final row = (await CareRepository(db).itemRows()).values.single;
    expect(row.displayName, 'Fictionol');
    expect(row.strengthText, '2.5 mg');
    expect(row.directionsText, 'TAKE 1 TABLET TWICE DAILY WITH FOOD');
    expect(row.din, '02345678');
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
}
