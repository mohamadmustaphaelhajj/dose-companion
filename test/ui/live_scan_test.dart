import 'package:dose_companion/data/local/database.dart';
import 'package:dose_companion/ui/app.dart';
import 'package:dose_companion/ui/live_scan_screen.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers.dart';

// Fictional label text, one frame at a time.
void main() {
  late AppDatabase db;
  late FakeLabelScanner scanner;
  late FakeLiveLabelReader live;

  setUp(() {
    scanner = FakeLabelScanner();
    live = FakeLiveLabelReader();
  });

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
          null,
          live,
        ),
        child: const DoseCompanionApp(),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('addMedication')));
    await tester.pumpAndSettle();
  }

  Future<void> step(WidgetTester tester) async {
    for (var i = 0; i < 6; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  Future<void> tapKey(WidgetTester tester, String key) async {
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.byKey(Key(key)),
      -200,
      scrollable: formScrollable(),
    );
    await tester.ensureVisible(find.byKey(Key(key)));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(Key(key)));
    await step(tester);
  }

  Future<void> frame(WidgetTester tester, String text) async {
    live.current.frame(text);
    await step(tester);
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

  test('a reading needs a name and strength, or two words', () {
    expect(scanReading('FICTIONOL 2.5 MG', vitamin: false), isNotNull);
    expect(scanReading('FICTIONOL', vitamin: false), isNull);
    expect(scanReading('2.5 MG', vitamin: false), isNull);
    expect(
      scanReading('FICTIONOL 2.5 MG', vitamin: false),
      isNot(scanReading('FICTIONOL 25 MG', vitamin: false)),
    );
    expect(scanReading('VITAMIN EXAMPLE 1000 IU', vitamin: true), isNotNull);
    expect(scanReading('', vitamin: true), isNull);
  });

  testWidgets('two agreeing frames fill the form', (tester) async {
    await openAdd(tester);
    await tapKey(tester, 'scanLabel');
    expect(find.byType(LiveScanScreen), findsOneWidget);
    await frame(tester, 'PHARMACIE EXEMPLE\nFICTIONOL 2.5 MG TABLET');
    expect(find.byType(LiveScanScreen), findsOneWidget);
    await frame(tester, 'PHARMACIE EXEMPLE\nFICTIONOL 2.5 MG TABLET\nTAKE 1');
    await tester.pumpAndSettle();
    expect(find.byType(LiveScanScreen), findsNothing);
    expect(live.current.closed, isTrue);
    expect(field(tester, 'nameField'), 'Fictionol');
    expect(field(tester, 'strengthField'), '2.5 mg');
    expect(scanner.reads, 0);
  });

  testWidgets('a misread frame between good ones decides nothing', (
    tester,
  ) async {
    await openAdd(tester);
    await tapKey(tester, 'scanLabel');
    await frame(tester, 'FICTIONOL 2.5 MG');
    await frame(tester, 'ONITEN 2.5 MG');
    await frame(tester, 'FICTIONOL 2.5 MG');
    await frame(tester, 'BLUR');
    expect(find.byType(LiveScanScreen), findsOneWidget);
    // The person can still take the latest readable view.
    await tester.tap(find.byKey(const Key('scanUseView')));
    await tester.pumpAndSettle();
    expect(field(tester, 'nameField'), 'Fictionol');
  });

  testWidgets('"Take a photo instead" reads one photo', (tester) async {
    scanner = FakeLabelScanner('FICTIONOL 2.5 MG');
    await openAdd(tester);
    await tapKey(tester, 'scanLabel');
    await tester.tap(find.byKey(const Key('scanPhoto')));
    await tester.pumpAndSettle();
    expect(scanner.reads, 1);
    expect(field(tester, 'strengthField'), '2.5 mg');
  });

  testWidgets('after 8 seconds it says how to hold the label', (tester) async {
    await openAdd(tester);
    await tapKey(tester, 'scanLabel');
    await tester.pump(const Duration(seconds: 8));
    expect(find.byKey(const Key('scanStuck')), findsOneWidget);
    await tester.tap(find.byKey(const Key('scanKeepTrying')));
    await step(tester);
    expect(find.byKey(const Key('scanHold')), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(live.current.closed, isTrue);
    expect(field(tester, 'nameField'), '');
  });

  testWidgets('a vitamin fills its words once two frames agree', (
    tester,
  ) async {
    await openAdd(tester);
    await tapKey(tester, 'kind-vitamin');
    await tester.pumpAndSettle();
    await tapKey(tester, 'scanLabel');
    await frame(tester, 'VITAMIN EXAMPLE\n1000 IU');
    await frame(tester, 'VITAMIN EXAMPLE\n1000 IU');
    await tester.pumpAndSettle();
    expect(find.byType(LiveScanScreen), findsNothing);
    expect(find.byKey(const Key('bottleWords')), findsOneWidget);
  });
}
