import 'package:domain/domain.dart';
import 'package:dose_companion/data/local/care_repository.dart';
import 'package:dose_companion/ui/app.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers.dart';

// Fictional medication only.
void main() {
  testWidgets('turning a bottle check off removes the button on Today', (
    tester,
  ) async {
    tester.platformDispatcher.localesTestValue = const [Locale('en')];
    addTearDown(tester.platformDispatcher.clearAllTestValues);
    final db = memoryDb();
    addTearDown(db.close);
    final clock = TestClock(DateTime.utc(2026, 12, 16, 12, 30));
    final repo = CareRepository(db);
    final patient = await repo.ensurePatient(
      displayName: 'Mom',
      language: 'en',
      timeZone: testZone,
      now: DateTime.utc(2026, 12, 16, 11),
    );
    final id = await repo.addItem(
      const NewItem(
        displayName: 'Fictionol',
        strengthText: '2.5 mg',
        times: [LocalTime(8, 0)],
      ),
      patient: patient,
      now: DateTime.utc(2026, 12, 16, 11),
    );
    await tester.pumpWidget(
      ProviderScope(
        overrides: testOverrides(db, clock),
        child: const DoseCompanionApp(),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('checkBottle')), findsOneWidget);

    await tester.tap(find.byKey(const Key('medicationsButton')));
    await tester.pumpAndSettle();
    final toggle = find.byKey(Key('bottleCheck-$id'));
    expect(tester.widget<SwitchListTile>(toggle).value, isTrue);
    await tester.tap(toggle);
    await tester.pumpAndSettle();
    expect(tester.widget<SwitchListTile>(toggle).value, isFalse);

    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('checkBottle')), findsNothing);
    // "Taken" is untouched.
    expect(find.byKey(const Key('takenButton')), findsOneWidget);
  });
}
