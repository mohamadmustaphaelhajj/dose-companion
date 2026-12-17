import 'dart:convert';

import 'package:domain/domain.dart';
import 'package:dose_companion/app/benchmarks.dart';
import 'package:dose_companion/data/local/care_repository.dart';
import 'package:dose_companion/data/local/database.dart';
import 'package:dose_companion/scan/live_label_reader.dart';
import 'package:dose_companion/ui/app.dart';
import 'package:dose_companion/ui/live_bottle_screen.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers.dart';

// Fictional medications and labels only. The camera is a fake that the
// test feeds one frame of text at a time.
void main() {
  late AppDatabase db;
  late FakeLabelScanner scanner;
  late FakeLiveLabelReader live;

  Future<void> pump(WidgetTester tester) async {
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
    for (final item in const [
      NewItem(
        displayName: 'Fictionol',
        strengthText: '2.5 mg',
        times: [LocalTime(8, 0)],
      ),
      NewItem(
        displayName: 'Exemplol',
        strengthText: '50 mg',
        times: [LocalTime(20, 0)],
      ),
    ]) {
      await repo.addItem(
        item,
        patient: patient,
        now: DateTime.utc(2026, 12, 16, 11),
      );
    }
    await tester.pumpWidget(
      ProviderScope(
        overrides: testOverrides(
          db,
          clock,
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
  }

  // The live screen has a spinner, so pumpAndSettle would never settle.
  Future<void> step(WidgetTester tester) async {
    for (var i = 0; i < 6; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  Finder checkButton() => find.descendant(
    of: find.ancestor(of: find.text('Fictionol'), matching: find.byType(Card)),
    matching: find.byKey(const Key('checkBottle')),
  );

  Future<void> openLive(WidgetTester tester) async {
    await tester.ensureVisible(checkButton());
    await tester.tap(checkButton());
    await step(tester);
  }

  Future<void> frame(WidgetTester tester, String text) async {
    live.current.frame(text);
    await step(tester);
  }

  Future<List<Map<String, Object?>>> takes() async => [
    for (final e in await db.select(db.doseEvents).get())
      if (e.type == 'taken')
        {
          'verification': jsonDecode(e.verification),
          'evidence': e.evidenceLevel,
        },
  ];

  setUp(() {
    Benchmarks.reset();
    scanner = FakeLabelScanner();
    live = FakeLiveLabelReader();
  });

  testWidgets('two agreeing frames confirm the right bottle', (tester) async {
    await pump(tester);
    await openLive(tester);
    expect(find.byType(LiveBottleScreen), findsOneWidget);
    expect(find.byKey(const Key('livePreview')), findsOneWidget);
    expect(
      find.text('Hold the Fictionol 2.5 mg label in front of the camera'),
      findsOneWidget,
    );
    // The back camera reads labels.
    expect(live.opened, [false]);

    await frame(tester, 'FICTIONOL 2.5 MG');
    // One frame alone never decides (spec 8.1).
    expect(find.byType(LiveBottleScreen), findsOneWidget);

    await frame(tester, 'FICTIONOL 2.5 MG\nTAKE 1 TABLET DAILY');
    expect(find.byType(LiveBottleScreen), findsNothing);
    expect(live.current.closed, isTrue);
    expect(find.text('This is Fictionol 2.5 mg.'), findsOneWidget);
    // Timed for the phone check (spec 17).
    expect(Benchmarks.cameraStarts, hasLength(1));
    expect(Benchmarks.bottleChecks, hasLength(1));

    await tester.tap(find.byKey(const Key('dialogConfirm')));
    await tester.pumpAndSettle();
    expect(find.text('Take it early?'), findsOneWidget);
    await tester.tap(find.byKey(const Key('dialogConfirm')));
    await tester.pumpAndSettle();
    final recorded = await takes();
    expect(recorded.single['verification'], {'bottle': 'label_exact'});
    expect(recorded.single['evidence'], 'self_reported');
    expect(scanner.reads, 0);
  });

  testWidgets('a reading that flips between frames decides nothing', (
    tester,
  ) async {
    await pump(tester);
    await openLive(tester);
    await frame(tester, 'FICTIONOL 2.5 MG');
    await frame(tester, 'FICTIONOL 25 MG');
    await frame(tester, 'FICTIONOL 2.5 MG');
    // An unreadable frame in between breaks the run too.
    await frame(tester, 'FICT');
    await frame(tester, 'FICTIONOL 2.5 MG');
    expect(find.byType(LiveBottleScreen), findsOneWidget);

    // Two frames agreeing on the other strength: flagged, not accepted.
    await frame(tester, 'FICTIONOL 25 MG');
    await frame(tester, 'FICTIONOL 25 MG');
    expect(find.byType(LiveBottleScreen), findsNothing);
    expect(find.byKey(const Key('bottleDifferent')), findsOneWidget);
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    expect(await takes(), isEmpty);
  });

  testWidgets('another of the person\'s medications is named', (tester) async {
    await pump(tester);
    await openLive(tester);
    await frame(tester, 'EXEMPLOL 50 MG');
    await frame(tester, 'EXEMPLOL 50 MG');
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

  testWidgets('no progress for 8 seconds offers a way out', (tester) async {
    await pump(tester);
    await openLive(tester);
    await frame(tester, 'BLURRY');
    // 1.2 s of opening and one frame, plus 6 s: not yet.
    await tester.pump(const Duration(seconds: 6));
    expect(find.byKey(const Key('liveStuck')), findsNothing);
    await tester.pump(const Duration(seconds: 1));
    expect(find.byKey(const Key('liveStuck')), findsOneWidget);

    await tester.tap(find.byKey(const Key('liveKeepTrying')));
    await step(tester);
    expect(find.byKey(const Key('liveHold')), findsOneWidget);
    await tester.pump(liveCheckTimeout);
    expect(find.byKey(const Key('liveStuck')), findsOneWidget);

    await tester.tap(find.byKey(const Key('liveLogMyself')));
    await tester.pumpAndSettle();
    expect(live.current.closed, isTrue);
    // The usual early-dose question, then an ordinary self-reported take.
    expect(find.text('Take it early?'), findsOneWidget);
    await tester.tap(find.byKey(const Key('dialogConfirm')));
    await tester.pumpAndSettle();
    final recorded = await takes();
    expect(recorded.single['verification'], isEmpty);
    expect(recorded.single['evidence'], 'self_reported');
  });

  testWidgets('"Take a photo instead" reads one photo', (tester) async {
    scanner = FakeLabelScanner('FICTIONOL 2.5 MG');
    await pump(tester);
    await openLive(tester);
    await tester.tap(find.byKey(const Key('livePhoto')));
    await tester.pumpAndSettle();
    expect(live.current.closed, isTrue);
    expect(scanner.reads, 1);
    expect(find.byKey(const Key('bottleRight')), findsOneWidget);
  });

  testWidgets('a camera that will not start falls back to a photo', (
    tester,
  ) async {
    scanner = FakeLabelScanner('FICTIONOL 2.5 MG');
    live = FakeLiveLabelReader(CameraProblem.unavailable);
    await pump(tester);
    await openLive(tester);
    await tester.pumpAndSettle();
    expect(find.byType(LiveBottleScreen), findsNothing);
    expect(scanner.reads, 1);
    expect(find.byKey(const Key('bottleRight')), findsOneWidget);
  });

  testWidgets('a refused camera explains how to allow it', (tester) async {
    live = FakeLiveLabelReader(CameraProblem.denied);
    await pump(tester);
    await openLive(tester);
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('cameraDenied')), findsOneWidget);
    expect(find.textContaining('allow Camera'), findsOneWidget);
    expect(scanner.reads, 0);
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    // "Taken" still works without the camera.
    expect(find.byKey(const Key('cameraDenied')), findsNothing);
    expect(await takes(), isEmpty);
  });

  testWidgets('switching cameras restarts the reading on the other side', (
    tester,
  ) async {
    await pump(tester);
    await openLive(tester);
    final first = live.current;
    await frame(tester, 'FICTIONOL 2.5 MG');
    await tester.tap(find.byKey(const Key('liveSwitch')));
    await step(tester);
    expect(first.closed, isTrue);
    expect(live.opened, [false, true]);
    // The earlier frame doesn't count toward the new camera's run.
    await frame(tester, 'FICTIONOL 2.5 MG');
    expect(find.byType(LiveBottleScreen), findsOneWidget);
    await frame(tester, 'FICTIONOL 2.5 MG');
    expect(find.byKey(const Key('bottleRight')), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();

    // The next check starts on the side last used on this phone.
    await openLive(tester);
    expect(live.opened, [false, true, true]);
    await tester.pageBack();
    await tester.pumpAndSettle();
  });

  testWidgets('the camera stops in the background and on Back', (tester) async {
    await pump(tester);
    await openLive(tester);
    final first = live.current;
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    await step(tester);
    expect(first.closed, isTrue);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await step(tester);
    expect(live.sessions, hasLength(2));
    expect(live.current.closed, isFalse);

    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.byType(LiveBottleScreen), findsNothing);
    expect(live.current.closed, isTrue);
    expect(await takes(), isEmpty);
  });
}
