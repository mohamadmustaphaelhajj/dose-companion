import 'package:dose_companion/data/local/care_repository.dart';
import 'package:dose_companion/data/local/database.dart';
import 'package:dose_companion/scan/label_scanner.dart';
import 'package:dose_companion/ui/app.dart';
import 'package:dose_companion/ui/mark_photo_screen.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers.dart';

// Fictional label lines and boxes; the photo path does not exist, so the
// screen shows its placeholder behind the boxes.
MarkablePhoto _photo(List<String> lines) => MarkablePhoto(
  path: '/nonexistent/fictional.jpg',
  size: const Size(400, 300),
  lines: [
    for (final (i, text) in lines.indexed)
      (text: text, box: Rect.fromLTWH(20, 20.0 + i * 60, 300, 40)),
  ],
);

void main() {
  late AppDatabase db;
  late FakeLabelScanner scanner;

  setUp(() => scanner = FakeLabelScanner());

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

  Future<void> tapKey(WidgetTester tester, String key) async {
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pumpAndSettle();
    final target = find.byKey(Key(key));
    await tester.ensureVisible(target);
    await tester.pumpAndSettle();
    await tester.tap(target);
    await tester.pumpAndSettle();
  }

  Future<void> openMark(WidgetTester tester) async {
    if (find.byKey(const Key('nameField')).evaluate().isEmpty) {
      await openAdd(tester);
    }
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.byKey(const Key('markOnPhoto')),
      -200,
      scrollable: formScrollable(),
    );
    await tapKey(tester, 'markOnPhoto');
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

  test('a marked line gives the name or strength', () {
    expect(markedStrength('Strength: 2.5MG'), '2.5 mg');
    expect(markedName('  Fictlonol  '), 'Fictlonol');
  });

  testWidgets('marking the name and strength fills them, and a corrected '
      'name keeps the reading as an alias', (tester) async {
    scanner.markable = _photo([
      'FICTIONAL PHARMACY',
      'Fictlonol',
      '2.5 mg',
      'Take 1 tablet twice daily',
    ]);
    await openMark(tester);
    expect(find.byType(MarkPhotoScreen), findsOneWidget);
    final done = find.byKey(const Key('markDone'));
    expect(tester.widget<FilledButton>(done).onPressed, isNull);

    await tapKey(tester, 'box-1');
    await tapKey(tester, 'markName');
    await tapKey(tester, 'line-2');
    await tapKey(tester, 'markStrength');
    await tapKey(tester, 'markDone');

    expect(find.byType(MarkPhotoScreen), findsNothing);
    expect(scanner.markDisposed, 1);
    expect(field(tester, 'nameField'), 'Fictlonol');
    expect(field(tester, 'strengthField'), '2.5 mg');

    await tester.enterText(find.byKey(const Key('nameField')), 'Fictionol');
    await tapKey(tester, 'saveButton');
    final row = (await CareRepository(db).itemRows()).values.single;
    expect(row.displayName, 'Fictionol');
    expect(row.aliases, '["Fictlonol"]');
  });

  testWidgets('one line per field: marking another line as name moves it', (
    tester,
  ) async {
    scanner.markable = _photo(['Fictlonol', 'Fictionol']);
    await openMark(tester);
    await tapKey(tester, 'line-0');
    await tapKey(tester, 'markName');
    await tapKey(tester, 'line-1');
    await tapKey(tester, 'markName');
    await tapKey(tester, 'markDone');
    expect(field(tester, 'nameField'), 'Fictionol');
  });

  testWidgets('a vitamin\'s marked lines become tapped words', (tester) async {
    scanner.markable = _photo(['NATUREX', 'Vitamin D3', '1000 IU']);
    await openAdd(tester);
    await tester.tap(find.byKey(const Key('kind-vitamin')));
    await tester.pumpAndSettle();
    await openMark(tester);
    await tapKey(tester, 'box-0');
    await tapKey(tester, 'line-1');
    await tapKey(tester, 'markDone');
    final chip = tester.widget<FilterChip>(
      find.widgetWithText(FilterChip, 'NATUREX'),
    );
    expect(chip.selected, isTrue);
    expect(
      tester.widget<FilterChip>(find.widgetWithText(FilterChip, 'D3')).selected,
      isTrue,
    );
    expect(field(tester, 'nameField'), contains('NATUREX'));
    expect(scanner.markDisposed, 1);
  });

  testWidgets('going back changes nothing and deletes the photo', (
    tester,
  ) async {
    scanner.markable = _photo(['Fictlonol', '2.5 mg']);
    await openMark(tester);
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(field(tester, 'nameField'), '');
    expect(scanner.markDisposed, 1);
  });

  testWidgets('a photo with no text says so', (tester) async {
    scanner.markable = _photo([]);
    await openMark(tester);
    expect(find.byKey(const Key('markNothing')), findsOneWidget);
    expect(find.byType(MarkPhotoScreen), findsNothing);
    expect(scanner.markDisposed, 1);
  });

  testWidgets('a read failure is explained', (tester) async {
    scanner
      ..markable = _photo(['x'])
      ..failure = 'fictional failure';
    await openMark(tester);
    expect(find.byKey(const Key('readFailure')), findsOneWidget);
  });
}
