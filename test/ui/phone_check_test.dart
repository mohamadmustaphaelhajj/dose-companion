import 'package:dose_companion/app/benchmarks.dart';
import 'package:dose_companion/data/local/database.dart';
import 'package:dose_companion/scan/live_label_reader.dart';
import 'package:dose_companion/ui/app.dart';
import 'package:dose_companion/ui/phone_check_screen.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers.dart';

void main() {
  late AppDatabase db;
  late FakeLiveLabelReader live;

  setUp(() {
    Benchmarks.reset();
    live = FakeLiveLabelReader();
  });

  Future<void> open(WidgetTester tester) async {
    tester.platformDispatcher.localesTestValue = const [Locale('en')];
    addTearDown(tester.platformDispatcher.clearAllTestValues);
    db = memoryDb();
    addTearDown(db.close);
    final clock = TestClock(DateTime.utc(2026, 12, 16, 12, 30));
    await tester.pumpWidget(
      ProviderScope(
        overrides: testOverrides(db, clock, null, null, true, null, null, live),
        child: const DoseCompanionApp(),
      ),
    );
    await tester.pumpAndSettle();
    await tester.longPress(find.byKey(const Key('todayTitle')));
    await tester.pumpAndSettle();
  }

  String subtitle(WidgetTester tester, int i) {
    final tile = tester.widget<ListTile>(find.byKey(Key('measure-$i')));
    return (tile.subtitle! as Text).data!;
  }

  testWidgets('a long press on Today opens the phone check', (tester) async {
    await open(tester);
    expect(find.byType(PhoneCheckScreen), findsOneWidget);
    // Camera, frames and bottle checks are not measured until tried.
    expect(subtitle(tester, 1), startsWith('Not measured yet'));
    expect(subtitle(tester, 4), startsWith('Not measured yet'));
  });

  testWidgets('the camera test reports frame and reading rates', (
    tester,
  ) async {
    await open(tester);
    await tester.ensureVisible(find.byKey(const Key('testCamera')));
    await tester.tap(find.byKey(const Key('testCamera')));
    await tester.pump();
    await tester.pump();
    expect(find.byKey(const Key('livePreview')), findsOneWidget);
    live.current.stats
      ..framesSeen = 240
      ..framesRead = 30
      ..readTime = const Duration(seconds: 3);
    await tester.pump(cameraTestLength);
    await tester.pumpAndSettle();
    expect(live.current.closed, isTrue);
    expect(find.byKey(const Key('livePreview')), findsNothing);
    expect(subtitle(tester, 2), startsWith('24.0 per second'));
    expect(subtitle(tester, 3), startsWith('3.0 per second, 100 ms each'));
    expect(subtitle(tester, 5), startsWith('0 ·'));
    expect(subtitle(tester, 6), startsWith('0 ·'));
  });

  testWidgets('a refused camera is reported', (tester) async {
    live = FakeLiveLabelReader(CameraProblem.denied);
    await open(tester);
    await tester.ensureVisible(find.byKey(const Key('testCamera')));
    await tester.tap(find.byKey(const Key('testCamera')));
    await tester.pumpAndSettle();
    expect(find.text('Camera access is off for this app.'), findsOneWidget);
  });

  testWidgets('saving is timed and the results can be copied', (tester) async {
    String? copied;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'Clipboard.setData') {
          copied = (call.arguments as Map)['text'] as String;
        }
        return null;
      },
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        null,
      ),
    );
    Benchmarks.bottleChecks.add(const Duration(milliseconds: 1500));
    await open(tester);
    await tester.runAsync(() async {
      await tester.ensureVisible(find.byKey(const Key('testWrite')));
      await tester.tap(find.byKey(const Key('testWrite')));
      await Future<void>.delayed(const Duration(milliseconds: 200));
    });
    await tester.pumpAndSettle();
    expect(subtitle(tester, 8), matches(RegExp(r'^\d+ ms')));

    await tester.ensureVisible(find.byKey(const Key('copyResults')));
    await tester.tap(find.byKey(const Key('copyResults')));
    await tester.pumpAndSettle();
    expect(copied, startsWith('Dose Companion phone check\n'));
    expect(copied, contains('Bottle checks this run (1): 1.50 s'));
    expect(copied, contains('Camera frames: not measured'));
  });
}
