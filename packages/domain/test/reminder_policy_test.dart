// Ported from the pilot's ReminderChecks (13 checks).
import 'package:domain/domain.dart';
import 'package:test/test.dart';

void main() {
  final noon = DateTime.utc(2026, 11, 19, 12);
  final expiry = noon.add(const Duration(hours: 2));

  group('delivery limits', () {
    test(
      'normal alerts are bounded',
      () => expect(ReminderPolicy.deliveryLimit(Priority.normal), 2),
    );
    test(
      'important alerts are bounded',
      () => expect(ReminderPolicy.deliveryLimit(Priority.important), 3),
    );
    test(
      'high alerts are bounded',
      () => expect(ReminderPolicy.deliveryLimit(Priority.high), 4),
    );
  });

  group('follow-ups', () {
    test('normal follow-up after 30 min', () {
      expect(
        ReminderPolicy.afterDelivery(Priority.normal, 1, noon, expiry),
        noon.add(const Duration(minutes: 30)),
      );
    });
    test('important follow-up after 15 min', () {
      expect(
        ReminderPolicy.afterDelivery(Priority.important, 1, noon, expiry),
        noon.add(const Duration(minutes: 15)),
      );
    });
    test('high follow-up after 10 min', () {
      expect(
        ReminderPolicy.afterDelivery(Priority.high, 1, noon, expiry),
        noon.add(const Duration(minutes: 10)),
      );
    });
    test('stop at the delivery limit', () {
      expect(
        ReminderPolicy.afterDelivery(Priority.high, 4, noon, expiry),
        isNull,
      );
    });
    test('do not repeat at or after expiry', () {
      expect(
        ReminderPolicy.afterDelivery(
          Priority.normal,
          1,
          expiry.subtract(const Duration(minutes: 30)),
          expiry,
        ),
        isNull,
      );
    });
  });

  group('snooze', () {
    test('snooze is ten minutes', () {
      expect(
        ReminderPolicy.snooze(noon, expiry),
        noon.add(const Duration(minutes: 10)),
      );
    });
    test('snooze cannot cross expiry', () {
      expect(
        ReminderPolicy.snooze(
          expiry.subtract(const Duration(minutes: 5)),
          expiry,
        ),
        isNull,
      );
    });
  });

  group('window', () {
    final twelveThirty = noon.add(const Duration(minutes: 30));
    final slots = [
      noon,
      twelveThirty,
      noon.add(const Duration(days: 1)),
      twelveThirty.add(const Duration(days: 1)),
    ];
    test('repeats stop at the next scheduled dose', () {
      expect(ReminderPolicy.expiresAt(noon, slots), twelveThirty);
    });
    test('final daily dose has a two-hour window', () {
      expect(
        ReminderPolicy.expiresAt(twelveThirty, slots),
        twelveThirty.add(const Duration(hours: 2)),
      );
    });
    test('expiry respects the next dose across midnight', () {
      final late = DateTime.utc(2026, 11, 19, 23, 50);
      final early = DateTime.utc(2026, 11, 20, 0, 10);
      expect(
        ReminderPolicy.expiresAt(late, [
          DateTime.utc(2026, 11, 19, 0, 10),
          late,
          early,
        ]),
        early,
      );
    });
  });
}
