import 'package:dose_companion/ui/app.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers.dart';

void main() {
  late TestClock clock;
  late FakeNotifications notifications;

  Future<void> pump(WidgetTester tester, {FakeNotifications? fake}) async {
    tester.platformDispatcher.localesTestValue = const [Locale('en')];
    addTearDown(tester.platformDispatcher.clearAllTestValues);
    final db = memoryDb();
    addTearDown(db.close);
    // 2026-12-16 06:00 in Toronto.
    clock = TestClock(DateTime.utc(2026, 12, 16, 11));
    notifications = fake ?? FakeNotifications();
    await tester.pumpWidget(
      ProviderScope(
        overrides: testOverrides(db, clock, notifications),
        child: const DoseCompanionApp(),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> addMedication(WidgetTester tester, String name) async {
    await tester.tap(find.byKey(const Key('addMedication')));
    await tester.pumpAndSettle();
    for (final (key, text) in [
      ('nameField', name),
      ('strengthField', '10 mg'),
    ]) {
      await tester.scrollUntilVisible(
        find.byKey(Key(key)),
        200,
        scrollable: formScrollable(),
      );
      await tester.enterText(find.byKey(Key(key)), text);
    }
    await tester.scrollUntilVisible(
      find.byKey(const Key('saveButton')),
      200,
      scrollable: formScrollable(),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('saveButton')));
    await tester.pumpAndSettle();
  }

  testWidgets('empty state invites adding a medication', (tester) async {
    await pump(tester);
    expect(find.byKey(const Key('todayEmpty')), findsOneWidget);
    expect(notifications.initialized, isTrue);
    // Permissions are asked in first-launch setup, never by Today itself.
    expect(notifications.permissionAsked, 0);
    expect(notifications.notificationsAsked, 0);
    expect(notifications.scheduled, isEmpty);
  });

  testWidgets('setup card appears when reminders are blocked', (tester) async {
    final fake = FakeNotifications()
      ..current = (notifications: false, exactAlarms: false);
    await pump(tester, fake: fake);
    expect(find.byKey(const Key('reminderSetupCard')), findsOneWidget);
    expect(find.textContaining('Allow notifications'), findsOneWidget);
    expect(find.textContaining('Allow alarms'), findsOneWidget);
    fake.grantOnAsk = (notifications: true, exactAlarms: true);
    await tester.tap(find.byKey(const Key('setupButton')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('reminderSetupCard')), findsNothing);
    expect(fake.permissionAsked, 1);
  });

  testWidgets('no setup card when reminders work', (tester) async {
    await pump(tester);
    expect(find.byKey(const Key('reminderSetupCard')), findsNothing);
    expect(find.byKey(const Key('batteryCard')), findsNothing);
  });

  testWidgets('battery card asks once reminders work', (tester) async {
    final fake = FakeNotifications()..battery = false;
    await pump(tester, fake: fake);
    expect(find.byKey(const Key('batteryCard')), findsOneWidget);
    expect(find.text('Keep reminders on time'), findsOneWidget);
    await tester.tap(find.byKey(const Key('batteryButton')));
    await tester.pumpAndSettle();
    expect(fake.batteryAsked, 1);
    expect(find.byKey(const Key('batteryCard')), findsNothing);
  });

  testWidgets('battery card waits until notifications are allowed', (
    tester,
  ) async {
    final fake = FakeNotifications()
      ..battery = false
      ..current = (notifications: false, exactAlarms: true);
    await pump(tester, fake: fake);
    expect(find.byKey(const Key('reminderSetupCard')), findsOneWidget);
    expect(find.byKey(const Key('batteryCard')), findsNothing);
  });

  testWidgets('returning to the app re-checks battery state', (tester) async {
    final fake = FakeNotifications()..battery = false;
    await pump(tester, fake: fake);
    fake.battery = true; // changed in system settings
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('batteryCard')), findsNothing);
  });

  testWidgets('a name is required', (tester) async {
    await pump(tester);
    await tester.tap(find.byKey(const Key('addMedication')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('saveButton')));
    await tester.pumpAndSettle();
    expect(find.text('Enter a name.'), findsOneWidget);
  });

  testWidgets('add, take, undo', (tester) async {
    await pump(tester);
    await addMedication(tester, 'Fictionol');
    expect(find.text('Fictionol'), findsOneWidget);
    expect(find.text('10 mg'), findsOneWidget);
    expect(find.text('Due'), findsOneWidget);
    expect(notifications.scheduled.first.$2.title, 'Time for your medication');
    expect(notifications.scheduled.first.$2.body, 'Fictionol');

    clock.now = DateTime.utc(2026, 12, 16, 13, 3); // 08:03 Toronto
    await tester.tap(find.byKey(const Key('takenButton')));
    await tester.pumpAndSettle();
    expect(find.textContaining('Taken at'), findsOneWidget);
    expect(find.byKey(const Key('takenButton')), findsNothing);
    // Today's reminders are gone; tomorrow's remain.
    expect(notifications.scheduled.first.$1.at, DateTime.utc(2026, 12, 17, 13));

    await tester.tap(find.byKey(const Key('undoButton')));
    await tester.pumpAndSettle();
    expect(find.text('Due'), findsOneWidget);
  });

  testWidgets('reminder buttons while the app is open', (tester) async {
    await pump(tester);
    expect(notifications.labels, (
      snooze: 'Snooze 10 min',
      unsure: "I'm not sure",
      check: 'Show the bottle',
    ));
    await addMedication(tester, 'Fictionol');
    final ring = notifications.scheduled.first;
    expect(ring.$2.snooze, 'Snooze 10 min');

    clock.now = DateTime.utc(2026, 12, 16, 13, 1); // 08:01 Toronto
    await tester.runAsync(
      () => notifications.onAction!('unsure', ring.$1.slotKeys),
    );
    await tester.pumpAndSettle();
    expect(find.text('Not sure'), findsOneWidget);
    // Unsure is never taken, and that dose's reminders stop.
    expect(find.byKey(const Key('takenButton')), findsOneWidget);
    expect(notifications.scheduled.first.$1.at, DateTime.utc(2026, 12, 17, 13));
  });

  testWidgets('taking early asks, and cancel records nothing', (tester) async {
    await pump(tester);
    await addMedication(tester, 'Fictionol');
    await tester.tap(find.byKey(const Key('takenButton')));
    await tester.pumpAndSettle();
    expect(find.text('Take it early?'), findsOneWidget);
    await tester.tap(find.byKey(const Key('dialogCancel')));
    await tester.pumpAndSettle();
    expect(find.text('Due'), findsOneWidget);

    await tester.tap(find.byKey(const Key('takenButton')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('dialogConfirm')));
    await tester.pumpAndSettle();
    expect(find.textContaining('Taken at'), findsOneWidget);
  });

  testWidgets('Arabic Today screen is right-to-left with a dose', (
    tester,
  ) async {
    tester.platformDispatcher.textScaleFactorTestValue = 2.0;
    await pump(tester);
    await tester.tap(find.byKey(const Key('languageButton')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('locale-ar')));
    await tester.pumpAndSettle();
    await addMedication(tester, 'Fictionol');
    expect(find.byKey(const Key('saveButton')), findsNothing);
    await tester.scrollUntilVisible(find.text('أخذته'), 100);
    expect(find.text('أخذته'), findsOneWidget);
    expect(
      Directionality.of(tester.element(find.text('Fictionol'))),
      TextDirection.rtl,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('History opens and starts empty', (tester) async {
    await pump(tester);
    await tester.tap(find.byKey(const Key('historyButton')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('historyEmpty')), findsOneWidget);
  });

  Finder keyStarting(String prefix) => find.byWidgetPredicate(
    (w) =>
        w.key is ValueKey<String> &&
        (w.key! as ValueKey<String>).value.startsWith(prefix),
  );

  testWidgets('change times and stop from My medications', (tester) async {
    await pump(tester);
    await addMedication(tester, 'Fictionol');
    await tester.tap(find.byKey(const Key('medicationsButton')));
    await tester.pumpAndSettle();
    expect(find.text('Fictionol'), findsOneWidget);
    expect(find.text('8:00 AM'), findsOneWidget);

    await tester.tap(keyStarting('changeTimes-'));
    await tester.pumpAndSettle();
    final name = tester.widget<TextField>(
      find.descendant(
        of: find.byKey(const Key('nameField')),
        matching: find.byType(TextField),
      ),
    );
    expect(name.enabled, isFalse);
    // Add 8:00 PM (the picker's default) and drop 8:00 AM.
    await tester.tap(find.byKey(const Key('addTimeButton')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Remove 8:00 AM'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('saveButton')));
    await tester.pumpAndSettle();
    expect(find.text('8:00 PM'), findsOneWidget);
    expect(find.text('8:00 AM'), findsNothing);
    expect(notifications.scheduled.first.$1.at, DateTime.utc(2026, 12, 17, 1));

    await tester.tap(keyStarting('stopMine-'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('dialogConfirm')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('medsEmpty')), findsOneWidget);
    expect(notifications.scheduled, isEmpty);
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('todayEmpty')), findsOneWidget);
  });

  testWidgets('a weekday medication: days are required, then listed', (
    tester,
  ) async {
    await pump(tester);
    await tester.tap(find.byKey(const Key('addMedication')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('nameField')), 'Weekly');
    Future<void> tapKey(String key) async {
      // A focused text field pulls the list back to itself.
      FocusManager.instance.primaryFocus?.unfocus();
      await tester.scrollUntilVisible(
        find.byKey(Key(key)),
        200,
        scrollable: formScrollable(),
      );
      await tester.ensureVisible(find.byKey(Key(key)));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(Key(key)));
      await tester.pumpAndSettle();
    }

    await tapKey('repeat-weekly');
    await tapKey('saveButton');
    await tester.scrollUntilVisible(
      find.text('Choose at least one day.'),
      200,
      scrollable: formScrollable(),
    );
    expect(find.text('Choose at least one day.'), findsOneWidget);
    await tapKey('weekday-1');
    await tapKey('weekday-3');
    await tapKey('saveButton');
    // Wednesday Dec 16: due today.
    expect(find.text('Weekly'), findsOneWidget);

    await tester.tap(find.byKey(const Key('medicationsButton')));
    await tester.pumpAndSettle();
    expect(find.text('Mon, Wed'), findsOneWidget);
  });

  testWidgets('an as-needed medication: no reminders, last taken, undo', (
    tester,
  ) async {
    await pump(tester);
    await tester.tap(find.byKey(const Key('addMedication')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('nameField')), 'Fictiprn');
    Future<void> tapKey(String key) async {
      // A focused text field pulls the list back to itself.
      FocusManager.instance.primaryFocus?.unfocus();
      await tester.scrollUntilVisible(
        find.byKey(Key(key)),
        200,
        scrollable: formScrollable(),
      );
      await tester.ensureVisible(find.byKey(Key(key)));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(Key(key)));
      await tester.pumpAndSettle();
    }

    await tapKey('repeat-asNeeded');
    expect(find.byKey(const Key('addTimeButton')), findsNothing);
    expect(find.byKey(const Key('priority-high')), findsNothing);
    await tapKey('labelHours');
    expect(find.text('At least 4 hours apart'), findsOneWidget);
    await tapKey('saveButton');

    expect(find.byKey(const Key('todayNothing')), findsOneWidget);
    expect(find.text('When needed'), findsOneWidget);
    expect(find.text('Not taken yet'), findsOneWidget);
    expect(notifications.scheduled, isEmpty);

    final take = find.byWidgetPredicate(
      (w) =>
          w.key is ValueKey<String> &&
          (w.key! as ValueKey<String>).value.startsWith('whenNeededTake-'),
    );
    await tester.tap(take);
    await tester.pumpAndSettle();
    final first = shownTime(DateTime.utc(2026, 12, 16, 11));
    expect(find.text('Last taken $first'), findsOneWidget);
    expect(find.text('Today: 1'), findsOneWidget);

    // An hour later: the label's 4-hour gap warns; cancel records nothing.
    clock.now = DateTime.utc(2026, 12, 16, 12);
    await tester.tap(take);
    await tester.pumpAndSettle();
    expect(
      find.text(
        'You took this at $first. The label says at least 4 hours apart.',
      ),
      findsOneWidget,
    );
    await tester.tap(find.byKey(const Key('dialogCancel')));
    await tester.pumpAndSettle();
    expect(find.text('Today: 1'), findsOneWidget);

    await tester.tap(
      find.byWidgetPredicate(
        (w) =>
            w.key is ValueKey<String> &&
            (w.key! as ValueKey<String>).value.startsWith('whenNeededUndo-'),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Not taken yet'), findsOneWidget);

    await tester.tap(find.byKey(const Key('medicationsButton')));
    await tester.pumpAndSettle();
    expect(find.text('Only when needed'), findsOneWidget);
    expect(
      find.byWidgetPredicate(
        (w) =>
            w.key is ValueKey<String> &&
            (w.key! as ValueKey<String>).value.startsWith('changeTimes-'),
      ),
      findsNothing,
    );
  });
}
