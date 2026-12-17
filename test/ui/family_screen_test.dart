import 'package:dose_companion/ui/app.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers.dart';

void main() {
  late FakeRemote remote;

  Future<void> openFamily(
    WidgetTester tester, {
    String? language,
    DateTime? at,
  }) async {
    tester.platformDispatcher.localesTestValue = const [Locale('en')];
    addTearDown(tester.platformDispatcher.clearAllTestValues);
    final db = memoryDb();
    addTearDown(db.close);
    final clock = TestClock(at ?? DateTime.utc(2026, 12, 16, 11));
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
    // First invite: family should see a real name, not "Me".
    expect(find.text('What name should your family see?'), findsOneWidget);
    await tester.enterText(find.byKey(const Key('patientNameField')), 'Mom');
    await tester.tap(find.byKey(const Key('nameSave')));
    await tester.pumpAndSettle();
    expect(find.text('ABCD 2340'), findsOneWidget);
    expect(remote.names.values, ['Mom']);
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
    await tester.enterText(find.byKey(const Key('patientNameField')), 'Mom');
    await tester.tap(find.byKey(const Key('nameSave')));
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
    await tester.enterText(find.byKey(const Key('patientNameField')), 'ماما');
    await tester.tap(find.byKey(const Key('nameSave')));
    await tester.pumpAndSettle();
    final code = find.byKey(const Key('inviteCode'));
    expect(Directionality.of(tester.element(code)), TextDirection.ltr);
  });

  group('helping a family member', () {
    final circle = 'circle-mom';
    final itemId = 'item-1';

    Map<String, List<Map<String, Object?>>> snapshot({
      List<Map<String, Object?>> events = const [],
      String? reportedAt,
    }) => {
      'persons': [
        {
          'id': 'mom',
          'role': 'patient',
          'display_name': 'Mom',
          'time_zone': testZone,
        },
        {
          'id': 'sam',
          'role': 'caregiver',
          'display_name': 'Sam',
          'auth_user_id': 'user-1',
          'removed_at': null,
        },
      ],
      'items': [
        {'id': itemId, 'display_name': 'Fictionol', 'archived_at': null},
      ],
      'schedules': [
        {
          'item_id': itemId,
          'version': 1,
          'pattern': 'daily_times',
          'time_zone': testZone,
          'effective_from': '2026-12-01T00:00:00Z',
          'locked_pattern': false,
          'times': ['08:00:00', '20:00:00'],
          'days_of_week': <int>[],
        },
      ],
      'events': events,
      'health': [
        if (reportedAt != null)
          {
            'reported_at': reportedAt,
            'notifications_enabled': true,
            'exact_alarms_enabled': true,
            'battery_optimized': true,
          },
      ],
    };

    Future<void> join(WidgetTester tester, String code) async {
      await tester.tap(find.byKey(const Key('joinButton')));
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const Key('codeField')), code);
      await tester.enterText(find.byKey(const Key('joinNameField')), 'Sam');
      await tester.tap(find.byKey(const Key('joinSubmit')));
      await tester.pumpAndSettle();
    }

    testWidgets('join with a code, then see their day', (tester) async {
      remote.joinable['ABCD2345'] = circle;
      remote.snapshots[circle] = snapshot(
        reportedAt: '2026-12-16T10:55:00Z',
        events: [
          {
            'id': 'e1',
            'slot_key': '$itemId|v1|2026-12-16|08:00|0',
            'item_id': itemId,
            'type': 'taken',
            'occurred_at': '2026-12-16T13:02:00Z',
            'recorded_at': '2026-12-16T13:02:00Z',
            'device_id': 'mom-phone',
            'created_by': 'mom',
            'evidence_level': 'self_reported',
          },
        ],
      );
      await openFamily(tester);
      await join(tester, 'abcd-2345');
      expect(remote.joined, [('ABCD2345', 'Sam')]);
      expect(find.byKey(const Key('joinSubmit')), findsNothing);

      await tester.tap(find.byKey(Key('helped-$circle')));
      await tester.pumpAndSettle();
      expect(find.text('Mom'), findsWidgets);
      expect(
        find.textContaining('Last update from their phone'),
        findsOneWidget,
      );
      expect(find.byKey(const Key('phoneHealth')), findsOneWidget);
      expect(find.byIcon(Icons.check_circle), findsNWidgets(2));
      expect(find.byIcon(Icons.warning_amber), findsOneWidget);
      expect(find.textContaining('Taken at'), findsOneWidget);
      expect(find.text('Due'), findsOneWidget);
    });

    testWidgets('the past week, newest first, with what was recorded', (
      tester,
    ) async {
      remote.helpedCircles.add(circle);
      remote.snapshots[circle] = snapshot(
        events: [
          {
            'id': 'e-dec15',
            'slot_key': '$itemId|v1|2026-12-15|08:00|0',
            'item_id': itemId,
            'type': 'taken',
            'occurred_at': '2026-12-15T13:04:00Z',
            'recorded_at': '2026-12-15T13:04:00Z',
            'device_id': 'mom-phone',
            'created_by': 'mom',
            'evidence_level': 'self_reported',
          },
        ],
      );
      await openFamily(tester);
      await tester.tap(find.byKey(Key('helped-$circle')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('helpedHistory')));
      await tester.pumpAndSettle();
      expect(find.text('History · Mom'), findsOneWidget);
      // Newest day first: yesterday's morning dose was taken.
      expect(find.text('Tuesday, December 15, 2026'), findsOneWidget);
      final first = find.byKey(Key('past-$itemId|v1|2026-12-15|08:00|0'));
      expect(
        find.descendant(of: first, matching: find.textContaining('Taken at')),
        findsOneWidget,
      );
      final evening = find.byKey(Key('past-$itemId|v1|2026-12-15|20:00|0'));
      expect(
        find.descendant(of: evening, matching: find.text('Missed')),
        findsOneWidget,
      );
      // Today is not part of history.
      expect(find.text('Wednesday, December 16, 2026'), findsNothing);
    });

    testWidgets('history offline says so and can retry', (tester) async {
      remote.helpedCircles.add(circle);
      remote.snapshots[circle] = snapshot();
      await openFamily(tester);
      await tester.tap(find.byKey(Key('helped-$circle')));
      await tester.pumpAndSettle();
      remote.offline = Exception('no network');
      await tester.tap(find.byKey(const Key('helpedHistory')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('historyOffline')), findsOneWidget);
      remote.offline = null;
      await tester.tap(find.text('Try again'));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('historyOffline')), findsNothing);
      expect(find.text('Tuesday, December 15, 2026'), findsOneWidget);
    });

    Future<void> openMom(
      WidgetTester tester, {
      required DateTime at,
      String? reportedAt,
      List<Map<String, Object?>> events = const [],
    }) async {
      remote.helpedCircles.add(circle);
      remote.snapshots[circle] = snapshot(
        reportedAt: reportedAt,
        events: events,
      );
      await openFamily(tester, at: at);
      await tester.tap(find.byKey(Key('helped-$circle')));
      await tester.pumpAndSettle();
    }

    testWidgets('a dose not recorded 30 minutes on shows a late banner', (
      tester,
    ) async {
      // 08:45 Toronto; her phone reported at 08:40.
      await openMom(
        tester,
        at: DateTime.utc(2026, 12, 16, 13, 45),
        reportedAt: '2026-12-16T13:40:00Z',
      );
      expect(find.text('0 of 1 taken so far today'), findsOneWidget);
      expect(find.byKey(const Key('lateBanner')), findsOneWidget);
      expect(find.text('Fictionol at 8:00 AM'), findsOneWidget);
      expect(find.byKey(const Key('phoneQuiet')), findsNothing);
    });

    testWidgets('late with a quiet phone says it may be offline', (
      tester,
    ) async {
      // Her phone last reported at 07:00, before the 08:00 dose.
      await openMom(
        tester,
        at: DateTime.utc(2026, 12, 16, 13, 45),
        reportedAt: '2026-12-16T12:00:00Z',
      );
      expect(find.byKey(const Key('lateBanner')), findsOneWidget);
      expect(
        find.text('No update from Mom’s phone since then. It may be offline.'),
        findsOneWidget,
      );
    });

    testWidgets('not late before 30 minutes, nor once taken', (tester) async {
      await openMom(tester, at: DateTime.utc(2026, 12, 16, 13, 20));
      expect(find.byKey(const Key('lateBanner')), findsNothing);
      expect(find.text('0 of 1 taken so far today'), findsOneWidget);
    });

    testWidgets('a taken dose counts and is never late', (tester) async {
      await openMom(
        tester,
        at: DateTime.utc(2026, 12, 16, 14),
        events: [
          {
            'id': 'e1',
            'slot_key': '$itemId|v1|2026-12-16|08:00|0',
            'item_id': itemId,
            'type': 'taken',
            'occurred_at': '2026-12-16T13:02:00Z',
            'recorded_at': '2026-12-16T13:02:00Z',
            'device_id': 'mom-phone',
            'created_by': 'mom',
            'evidence_level': 'self_reported',
          },
        ],
      );
      expect(find.text('1 of 1 taken so far today'), findsOneWidget);
      expect(find.byKey(const Key('lateBanner')), findsNothing);
    });

    testWidgets('as-needed takes today show for the family', (tester) async {
      final snap = snapshot(
        events: [
          {
            'id': 'prn-1',
            'slot_key': 'item-prn|prn|prn-1',
            'item_id': 'item-prn',
            'type': 'taken',
            'occurred_at': '2026-12-16T15:10:00Z',
            'recorded_at': '2026-12-16T15:10:00Z',
            'device_id': 'mom-phone',
            'created_by': 'mom',
            'evidence_level': 'self_reported',
          },
        ],
      );
      snap['items']!.add({
        'id': 'item-prn',
        'display_name': 'Fictiprn',
        'archived_at': null,
      });
      snap['schedules']!.add({
        'item_id': 'item-prn',
        'version': 1,
        'pattern': 'as_needed',
        'time_zone': testZone,
        'effective_from': '2026-12-01T00:00:00Z',
        'locked_pattern': false,
        'times': <String>[],
        'days_of_week': <int>[],
      });
      remote.helpedCircles.add(circle);
      remote.snapshots[circle] = snap;
      await openFamily(tester, at: DateTime.utc(2026, 12, 16, 16));
      await tester.tap(find.byKey(Key('helped-$circle')));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.byKey(const Key('helpedWhenNeeded-Fictiprn')),
        200,
        scrollable: formScrollable(),
      );
      expect(
        find.descendant(
          of: find.byKey(const Key('helpedWhenNeeded-Fictiprn')),
          matching: find.text(shownTime(DateTime.utc(2026, 12, 16, 15, 10))),
        ),
        findsOneWidget,
      );
    });

    testWidgets('a wrong or expired code says so and stays', (tester) async {
      remote.joinable['EXPD2345'] = 'error:code_expired';
      await openFamily(tester);
      await join(tester, 'WRNG2345');
      expect(
        find.text('That code doesn’t match. Check it and try again.'),
        findsOneWidget,
      );
      await tester.enterText(find.byKey(const Key('codeField')), 'EXPD2345');
      await tester.tap(find.byKey(const Key('joinSubmit')));
      await tester.pumpAndSettle();
      expect(find.textContaining('expired'), findsOneWidget);
      await tester.enterText(find.byKey(const Key('codeField')), 'ABC');
      await tester.tap(find.byKey(const Key('joinSubmit')));
      await tester.pumpAndSettle();
      expect(find.text('Enter the 8-character code.'), findsOneWidget);
      expect(remote.joined, isEmpty);
    });

    testWidgets('no report from their phone is said plainly', (tester) async {
      remote.helpedCircles.add(circle);
      remote.snapshots[circle] = snapshot();
      await openFamily(tester);
      await tester.tap(find.byKey(Key('helped-$circle')));
      await tester.pumpAndSettle();
      expect(find.textContaining('may be offline'), findsOneWidget);
      expect(find.byKey(const Key('phoneHealth')), findsNothing);
      expect(find.text('Due'), findsNWidgets(2));
    });

    testWidgets('record a dose for them, after asking', (tester) async {
      remote.helpedCircles.add(circle);
      remote.snapshots[circle] = snapshot();
      await openFamily(tester);
      await tester.tap(find.byKey(Key('helped-$circle')));
      await tester.pumpAndSettle();
      const key = 'record-item-1|v1|2026-12-16|08:00|0';
      await tester.tap(find.byKey(const Key(key)));
      await tester.pumpAndSettle();
      expect(find.text('Record Fictionol as taken?'), findsOneWidget);
      await tester.tap(find.byKey(const Key('dialogCancel')));
      await tester.pumpAndSettle();
      expect(remote.events, isEmpty);

      await tester.tap(find.byKey(const Key(key)));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('dialogConfirm')));
      await tester.pumpAndSettle();
      final row = remote.events.values.single;
      expect(row['type'], 'caregiver_recorded');
      expect(row['evidence_level'], 'caregiver_recorded');
      expect(row['created_by'], 'sam');
      expect(row['patient_id'], 'mom');
      expect(row['slot_key'], 'item-1|v1|2026-12-16|08:00|0');
    });

    testWidgets('add a medication for them, and stop one', (tester) async {
      remote.helpedCircles.add(circle);
      remote.snapshots[circle] = snapshot();
      await openFamily(tester);
      await tester.tap(find.byKey(Key('helped-$circle')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('med-item-1')), findsOneWidget);

      await tester.tap(find.byKey(const Key('helpedAddMedication')));
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const Key('nameField')), 'Fictiomab');
      await tester.enterText(find.byKey(const Key('strengthField')), '5 mg');
      for (final key in [
        'repeat-everyNDays',
        'moreDays',
        'priority-high',
        'saveButton',
      ]) {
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
      final item = remote.items.values.single;
      expect(item['priority'], 'high');
      expect(item['display_name'], 'Fictiomab');
      expect(item['patient_id'], 'mom');
      expect(item['created_zone'], testZone);
      final sched = remote.schedules.values.single;
      expect(sched['item_id'], item['id']);
      expect(sched['times'], ['08:00']);
      expect(sched['time_zone'], testZone);
      expect(sched['pattern'], 'every_n_days');
      expect(sched['every_n_days'], 3);
      // 08:00 is still ahead today, so counting starts today.
      expect(sched['anchor_date'], '2026-12-16');

      await tester.tap(find.byKey(const Key('stop-item-1')));
      await tester.pumpAndSettle();
      expect(find.text('Stop Fictionol?'), findsOneWidget);
      await tester.tap(find.byKey(const Key('dialogConfirm')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('med-item-1')), findsNothing);
      expect(find.text('Due'), findsNothing);
    });

    testWidgets('turn the bottle check off and on for them', (tester) async {
      remote.helpedCircles.add(circle);
      final snap = snapshot();
      snap['items']!.single.addAll({
        'kind': 'prescription',
        'strength_text': '2.5 mg',
        'verification_method': 'label_exact',
        'verification_params': <String, Object?>{},
      });
      remote.snapshots[circle] = snap;
      await openFamily(tester);
      await tester.tap(find.byKey(Key('helped-$circle')));
      await tester.pumpAndSettle();
      final toggle = find.byKey(const Key('helpedBottleCheck-item-1'));
      await tester.ensureVisible(toggle);
      expect(tester.widget<SwitchListTile>(toggle).value, isTrue);

      await tester.tap(toggle);
      await tester.pumpAndSettle();
      expect(remote.items['item-1']!['verification_method'], 'none');
      expect(
        remote.items['item-1']!['verification_updated_at'],
        '2026-12-16T11:00:00.000Z',
      );
      await tester.ensureVisible(toggle);
      expect(tester.widget<SwitchListTile>(toggle).value, isFalse);

      await tester.tap(toggle);
      await tester.pumpAndSettle();
      expect(remote.items['item-1']!['verification_method'], 'label_exact');
    });
  });
}
