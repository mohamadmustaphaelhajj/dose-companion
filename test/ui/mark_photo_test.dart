import 'package:dose_companion/data/local/care_repository.dart';
import 'package:dose_companion/data/local/database.dart';
import 'package:dose_companion/scan/label_scanner.dart';
import 'package:dose_companion/ui/app.dart';
import 'package:dose_companion/ui/mark_photo_screen.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers.dart';

// The photo path does not exist, so the screen shows its placeholder; what
// each highlighted area "reads" is fictional text fed to the fake scanner.
LabelPhoto _photo() =>
    LabelPhoto(path: '/nonexistent/fictional.jpg', size: const Size(400, 300));

void main() {
  late AppDatabase db;
  late FakeLabelScanner scanner;

  setUp(() => scanner = FakeLabelScanner());

  group('area helpers', () {
    test('the area read is a little wider and stays on the photo', () {
      const photo = Size(400, 300);
      final read = areaToRead(const Rect.fromLTWH(10, 10, 100, 40), photo);
      expect(read.left, lessThan(10));
      expect(read.width, greaterThan(100));
      expect(read.left, greaterThanOrEqualTo(0));
      final edge = areaToRead(const Rect.fromLTWH(350, 280, 50, 20), photo);
      expect(edge.right, 400);
      expect(edge.bottom, 300);
    });

    test('small areas are enlarged, up to 4 times, never shrunk', () {
      expect(areaScale(const Size(200, 40)), 4);
      expect(areaScale(const Size(800, 100)), 2);
      expect(areaScale(const Size(2000, 300)), 1);
    });

    test('a confirmed strength is normalized', () {
      expect(markedStrength('2.5MG'), '2.5 mg');
      expect(markedName('  Fictlonol \n tabs '), 'Fictlonol tabs');
    });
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
    await tester.ensureVisible(find.byKey(Key(key)));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(Key(key)));
    await tester.pumpAndSettle();
  }

  Future<void> startMarking(WidgetTester tester) async {
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.byKey(const Key('markOnPhoto')),
      -200,
      scrollable: formScrollable(),
    );
    await tapKey(tester, 'markOnPhoto');
  }

  /// Taps Done: reads what is inside the frame.
  Future<void> highlight(WidgetTester tester) async {
    await tester.tap(find.byKey(const Key('cropDone')));
    await tester.pumpAndSettle();
  }

  Future<void> confirm(WidgetTester tester, [String? corrected]) async {
    if (corrected != null) {
      await tester.enterText(find.byKey(const Key('areaText')), corrected);
      await tester.pumpAndSettle();
    }
    await tapKey(tester, 'areaConfirm');
  }

  String areaText(WidgetTester tester) => tester
      .widget<TextField>(find.byKey(const Key('areaText')))
      .controller!
      .text;

  String field(WidgetTester tester, String key) => tester
      .widget<TextField>(
        find.descendant(
          of: find.byKey(Key(key)),
          matching: find.byType(TextField),
        ),
      )
      .controller!
      .text;

  testWidgets('name photo, then strength photo, each highlighted and '
      'confirmed; a corrected name keeps the reading as an alias', (
    tester,
  ) async {
    scanner
      ..photos.addAll([_photo(), _photo()])
      ..areaTexts.addAll(['Fictlonol', '2.5MG']);
    await openAdd(tester);
    await startMarking(tester);
    expect(find.text('Step 1 of 2'), findsOneWidget);
    expect(
      find.text('Take a photo where the medication name is clear.'),
      findsOneWidget,
    );
    expect(find.byKey(const Key('markSkip')), findsNothing);
    await tapKey(tester, 'markTakePhoto');
    expect(find.byType(HighlightScreen), findsOneWidget);
    // The frame is there from the start; nothing is read until Done.
    expect(find.byKey(const Key('cropFrame')), findsOneWidget);
    expect(find.byKey(const Key('areaConfirm')), findsNothing);
    expect(scanner.areasRead, isEmpty);

    await highlight(tester);
    expect(scanner.areasRead, hasLength(1));
    final area = scanner.areasRead.single;
    expect(area.width, greaterThan(12));
    expect(area.right, lessThanOrEqualTo(400));
    expect(areaText(tester), 'Fictlonol');
    await confirm(tester, 'Fictionol');

    expect(find.text('Step 2 of 2'), findsOneWidget);
    await tapKey(tester, 'markTakePhoto');
    await highlight(tester);
    expect(areaText(tester), '2.5 mg');
    await confirm(tester);

    expect(find.byType(HighlightScreen), findsNothing);
    expect(scanner.photosTaken, 2);
    expect(scanner.photosDeleted, 2);
    expect(field(tester, 'nameField'), 'Fictionol');
    expect(field(tester, 'strengthField'), '2.5 mg');
    expect(
      find.text('From the line you marked. Please check it.'),
      findsNWidgets(2),
    );

    await tester.scrollUntilVisible(
      find.byKey(const Key('saveButton')),
      200,
      scrollable: formScrollable(),
    );
    await tapKey(tester, 'saveButton');
    final row = (await CareRepository(db).itemRows()).values.single;
    expect(row.displayName, 'Fictionol');
    expect(row.aliases, '["Fictlonol"]');
  });

  testWidgets('the strength step can be skipped', (tester) async {
    scanner
      ..photos.add(_photo())
      ..areaTexts.add('Fictionol');
    await openAdd(tester);
    await startMarking(tester);
    await tapKey(tester, 'markTakePhoto');
    await highlight(tester);
    await confirm(tester);
    await tapKey(tester, 'markSkip');
    expect(field(tester, 'nameField'), 'Fictionol');
    expect(field(tester, 'strengthField'), '');
    expect(scanner.photosTaken, 1);
  });

  testWidgets('retake asks for the same step again with a new photo', (
    tester,
  ) async {
    scanner
      ..photos.addAll([_photo(), _photo()])
      ..areaTexts.add('Fictionol');
    await openAdd(tester);
    await startMarking(tester);
    await tapKey(tester, 'markTakePhoto');
    await tapKey(tester, 'areaRetake');
    expect(scanner.photosDeleted, 1);
    expect(find.text('Step 1 of 2'), findsOneWidget);
    await tapKey(tester, 'markTakePhoto');
    await highlight(tester);
    await confirm(tester);
    expect(field(tester, 'nameField'), 'Fictionol');
    expect(scanner.photosTaken, 2);
  });

  testWidgets('a frame with no text says so', (tester) async {
    scanner.photos.add(_photo());
    await openAdd(tester);
    await startMarking(tester);
    await tapKey(tester, 'markTakePhoto');
    await highlight(tester);
    expect(find.byKey(const Key('areaNothing')), findsOneWidget);
    expect(find.byKey(const Key('areaConfirm')), findsNothing);
  });

  testWidgets('a vitamin has one step; its highlighted words are tapped', (
    tester,
  ) async {
    scanner
      ..photos.add(_photo())
      ..areaTexts.add('NATUREX Vitamin D3');
    await openAdd(tester);
    await tester.tap(find.byKey(const Key('kind-vitamin')));
    await tester.pumpAndSettle();
    await startMarking(tester);
    expect(find.text('Step 1 of 1'), findsOneWidget);
    await tapKey(tester, 'markTakePhoto');
    await highlight(tester);
    await confirm(tester);
    for (final word in ['NATUREX', 'D3']) {
      expect(
        tester
            .widget<FilterChip>(find.widgetWithText(FilterChip, word))
            .selected,
        isTrue,
      );
    }
    expect(field(tester, 'nameField'), contains('NATUREX'));
  });

  testWidgets('going back stops, keeps nothing new, deletes the photo', (
    tester,
  ) async {
    scanner
      ..photos.add(_photo())
      ..areaTexts.add('Fictionol');
    await openAdd(tester);
    await startMarking(tester);
    await tapKey(tester, 'markTakePhoto');
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsNothing);
    expect(field(tester, 'nameField'), '');
    expect(scanner.photosDeleted, 1);
  });

  testWidgets('cancel before the photo takes none', (tester) async {
    scanner.photos.add(_photo());
    await openAdd(tester);
    await startMarking(tester);
    await tapKey(tester, 'markStop');
    expect(scanner.photosTaken, 0);
    expect(find.byType(AlertDialog), findsNothing);
  });

  testWidgets('a camera failure is explained', (tester) async {
    scanner.failure = 'fictional failure';
    await openAdd(tester);
    await startMarking(tester);
    await tapKey(tester, 'markTakePhoto');
    expect(find.byKey(const Key('readFailure')), findsOneWidget);
  });

  Future<void> openCrop(WidgetTester tester) async {
    scanner
      ..photos.add(_photo())
      ..areaTexts.add('Fictionol');
    await openAdd(tester);
    await startMarking(tester);
    await tapKey(tester, 'markTakePhoto');
  }

  testWidgets('the first frame is a wide strip on the photo', (tester) async {
    await openCrop(tester);
    await highlight(tester);
    final area = scanner.areasRead.single;
    expect(area.width, greaterThan(area.height * 2));
    expect((Offset.zero & const Size(400, 300)).contains(area.center), isTrue);
    expect(area.center.dx, closeTo(200, 2));
    expect(areaText(tester), 'Fictionol');
  });

  testWidgets('dragging an edge in narrows the frame, which then settles '
      'and zooms', (tester) async {
    await openCrop(tester);
    final before = tester.getRect(find.byKey(const Key('frame-r')));
    await tester.drag(find.byKey(const Key('frame-r')), const Offset(-100, 0));
    await tester.pumpAndSettle();
    await highlight(tester);
    final area = scanner.areasRead.single;
    // 85% of the photo's width minus the part dragged away.
    expect(area.width, lessThan(400 * 0.85 - 20));
    expect(area.left, closeTo(400 * 0.075, 2));
    // After settling, the frame is centred again.
    final after = tester.getRect(find.byKey(const Key('frame-r')));
    expect(after, isNot(before));
  });

  testWidgets('moving the photo moves what is in the frame', (tester) async {
    await openCrop(tester);
    await tester.drag(find.byKey(const Key('frame-b')), const Offset(0, 40));
    await tester.pumpAndSettle();
    await tester.dragFrom(
      tester.getCenter(find.byKey(const Key('cropPhoto'))),
      const Offset(-50, 0),
    );
    await tester.pumpAndSettle();
    await highlight(tester);
    final area = scanner.areasRead.single;
    // Moving the photo left brings its right side into the frame.
    expect(area.center.dx, greaterThan(205));
  });

  testWidgets('pinching zooms in, so the frame holds a smaller area', (
    tester,
  ) async {
    await openCrop(tester);
    final center = tester.getCenter(find.byKey(const Key('cropPhoto')));
    final a = await tester.startGesture(center - const Offset(30, 0));
    final b = await tester.startGesture(center + const Offset(30, 0));
    for (var i = 0; i < 5; i++) {
      await a.moveBy(const Offset(-12, 0));
      await b.moveBy(const Offset(12, 0));
      await tester.pump();
    }
    await a.up();
    await b.up();
    await tester.pumpAndSettle();
    await highlight(tester);
    expect(scanner.areasRead.single.width, lessThan(400 * 0.85 * 0.7));
  });
}
