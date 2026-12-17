import 'package:dose_companion/ui/app.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers.dart';

void main() {
  late FakeRemote remote;

  Future<void> openFamily(WidgetTester tester, {String? language}) async {
    tester.platformDispatcher.localesTestValue = const [Locale('en')];
    addTearDown(tester.platformDispatcher.clearAllTestValues);
    final db = memoryDb();
    addTearDown(db.close);
    final clock = TestClock(DateTime.utc(2026, 12, 16, 11));
    await tester.pumpWidget(
      ProviderScope(
        overrides: testOverrides(db, clock, null, remote),
        child: const DoseCompanionApp(),
      ),
    );
    await tester.pumpAndSettle();
    if (language != null) {
      await tester.tap(find.byKey(const Key('languageButton')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(Key('locale-$language')));
      await tester.pumpAndSettle();
    }
    await tester.tap(find.byKey(const Key('familyButton')));
    await tester.pumpAndSettle();
  }

  setUp(() => remote = FakeRemote());

  testWidgets('add a family member shows a one-time code', (tester) async {
    await openFamily(tester);
    expect(find.byKey(const Key('familyEmpty')), findsOneWidget);
    // Opening the screen set up the patient and registered the circle.
    expect(remote.claims, hasLength(1));

    await tester.tap(find.byKey(const Key('inviteButton')));
    await tester.pumpAndSettle();
    expect(find.text('ABCD 2340'), findsOneWidget);
    expect(remote.invites.single.$2, 'caregiver');
    expect(find.textContaining('24 hours'), findsOneWidget);
    await tester.tap(find.byKey(const Key('dialogConfirm')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('inviteCode')), findsNothing);
  });

  testWidgets('lists caregivers and removes one after asking', (tester) async {
    remote.people.addAll([
      {'id': 'p1', 'role': 'patient', 'display_name': 'Me', 'removed_at': null},
      {
        'id': 'c1',
        'role': 'caregiver',
        'display_name': 'Sam',
        'removed_at': null,
      },
      {
        'id': 'c2',
        'role': 'caregiver',
        'display_name': 'Old phone',
        'removed_at': '2026-12-01T00:00:00Z',
      },
    ]);
    await openFamily(tester);
    expect(find.text('Sam'), findsOneWidget);
    expect(find.text('Old phone'), findsNothing);
    expect(find.text('Me'), findsNothing);

    await tester.tap(find.byKey(const Key('remove-c1')));
    await tester.pumpAndSettle();
    expect(find.text('Remove Sam?'), findsOneWidget);
    await tester.tap(find.byKey(const Key('dialogCancel')));
    await tester.pumpAndSettle();
    expect(find.text('Sam'), findsOneWidget);

    await tester.tap(find.byKey(const Key('remove-c1')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('dialogConfirm')));
    await tester.pumpAndSettle();
    expect(find.text('Sam'), findsNothing);
    expect(find.byKey(const Key('familyEmpty')), findsOneWidget);
  });

  testWidgets('offline: a clear message and retry', (tester) async {
    remote.offline = Exception('no network');
    await openFamily(tester);
    expect(find.byKey(const Key('familyOffline')), findsOneWidget);
    await tester.tap(find.byKey(const Key('inviteButton')));
    await tester.pumpAndSettle();
    expect(find.textContaining('needs the internet'), findsWidgets);
    expect(remote.invites, isEmpty);

    remote.offline = null;
    await tester.tap(find.byKey(const Key('retryButton')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('familyEmpty')), findsOneWidget);
  });

  testWidgets('Arabic: the code stays left-to-right', (tester) async {
    await openFamily(tester, language: 'ar');
    expect(find.text('العائلة'), findsWidgets);
    await tester.tap(find.byKey(const Key('inviteButton')));
    await tester.pumpAndSettle();
    final code = find.byKey(const Key('inviteCode'));
    expect(Directionality.of(tester.element(code)), TextDirection.ltr);
  });
}
