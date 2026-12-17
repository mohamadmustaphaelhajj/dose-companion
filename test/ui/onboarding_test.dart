import 'package:dose_companion/data/local/care_repository.dart';
import 'package:dose_companion/data/local/database.dart';
import 'package:dose_companion/ui/app.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers.dart';

void main() {
  late AppDatabase db;
  late FakeNotifications notifications;
  late FakeRemote remote;
  final clock = TestClock(DateTime.utc(2026, 12, 16, 11));

  setUp(() {
    db = memoryDb();
    notifications = FakeNotifications();
    remote = FakeRemote();
  });
  tearDown(() => db.close());

  /// Starts the app fresh on [db]. Reusing [db] is a restart.
  Future<void> launch(WidgetTester tester) async {
    tester.platformDispatcher.localesTestValue = const [Locale('en')];
    addTearDown(tester.platformDispatcher.clearAllTestValues);
    await tester.pumpWidget(
      ProviderScope(
        key: UniqueKey(),
        overrides: testOverrides(db, clock, notifications, remote, false),
        child: const DoseCompanionApp(),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> tap(WidgetTester tester, String key) async {
    await tester.tap(find.byKey(Key(key)));
    await tester.pumpAndSettle();
  }

  testWidgets('first launch: language, then one permission at a time', (
    tester,
  ) async {
    notifications
      ..current = (notifications: false, exactAlarms: false)
      ..battery = false;
    await launch(tester);
    expect(find.byKey(const Key('onboarding-welcome')), findsOneWidget);
    expect(find.textContaining('It is not medical advice.'), findsOneWidget);
    // Nothing is asked before the person chooses.
    expect(notifications.notificationsAsked, 0);

    await tap(tester, 'onboardLocale-fr');
    expect(find.text('Continuer'), findsOneWidget);
    await tap(tester, 'onboardContinue');
    expect(find.text('Qui utilise ce téléphone ?'), findsOneWidget);

    await tap(tester, 'rolePatient');
    expect(notifications.initialized, isTrue);
    expect(find.byKey(const Key('onboarding-notifications')), findsOneWidget);
    await tap(tester, 'onboardAllow');
    expect(notifications.notificationsAsked, 1);
    expect(notifications.alarmsAsked, 0);

    expect(find.byKey(const Key('onboarding-alarms')), findsOneWidget);
    await tap(tester, 'onboardNotNow');
    expect(notifications.alarmsAsked, 0);

    expect(find.byKey(const Key('onboarding-battery')), findsOneWidget);
    await tap(tester, 'onboardAllow');
    expect(notifications.batteryAsked, 1);

    // Done: Today, with the skipped alarm permission on the setup card.
    expect(find.byKey(const Key('todayEmpty')), findsOneWidget);
    expect(find.byKey(const Key('reminderSetupCard')), findsOneWidget);

    // A restart goes straight to Today, still in French.
    await launch(tester);
    expect(find.byKey(const Key('todayEmpty')), findsOneWidget);
    expect(find.byKey(const Key('onboarding-welcome')), findsNothing);
    expect(find.text('Ajouter un médicament'), findsOneWidget);
  });

  testWidgets('permissions already allowed: straight to Today', (tester) async {
    await launch(tester);
    await tap(tester, 'onboardContinue');
    await tap(tester, 'rolePatient');
    expect(find.byKey(const Key('todayEmpty')), findsOneWidget);
    expect(notifications.notificationsAsked, 0);
    expect(notifications.batteryAsked, 0);
  });

  testWidgets('a family member joins, then sees the people they help', (
    tester,
  ) async {
    remote.joinable['ABCD2345'] = 'circle-mom';
    remote.snapshots['circle-mom'] = {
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
      'items': [],
      'schedules': [],
      'events': [],
      'health': [],
    };
    await launch(tester);
    await tap(tester, 'onboardContinue');

    // Backing out of the code screen stays on the question.
    await tap(tester, 'roleHelper');
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('roleHelper')), findsOneWidget);

    await tap(tester, 'roleHelper');
    await tester.enterText(find.byKey(const Key('codeField')), 'ABCD2345');
    await tester.enterText(find.byKey(const Key('joinNameField')), 'Sam');
    await tap(tester, 'joinSubmit');
    expect(find.byKey(const Key('helped-circle-mom')), findsOneWidget);
    expect(find.text('Mom'), findsOneWidget);
    expect(find.text('Nothing late'), findsOneWidget);
    // A family member's phone is never asked for reminder permissions.
    expect(notifications.notificationsAsked, 0);

    await launch(tester);
    expect(find.byKey(const Key('helped-circle-mom')), findsOneWidget);

    await tap(tester, 'useRemindersHere');
    expect(find.byKey(const Key('todayEmpty')), findsOneWidget);
  });

  testWidgets('a phone set up before these steps opens on Today', (
    tester,
  ) async {
    await CareRepository(db).ensurePatient(
      displayName: 'Me',
      language: 'en',
      timeZone: testZone,
      now: clock.now,
    );
    await launch(tester);
    expect(find.byKey(const Key('todayEmpty')), findsOneWidget);
  });
}
