import 'priority.dart';
import 'reminder_policy.dart';

/// A dose slot that still needs reminding (not taken, skipped or unsure).
final class ReminderSlot {
  const ReminderSlot({
    required this.slotKey,
    required this.itemName,
    required this.scheduledAt,
    required this.expiresAt,
    this.priority = Priority.normal,
    this.snoozedUntil,
  });
  final String slotKey;
  final String itemName;
  final DateTime scheduledAt;
  final DateTime expiresAt;
  final Priority priority;

  /// Set when the person tapped "Snooze": nothing is delivered before this
  /// instant, and the snoozed reminder rings again (spec 7.2).
  final DateTime? snoozedUntil;
}

/// One local notification to schedule. Doses due at the same instant share
/// one notification, so a 4-pill morning is one alert, not four (decision 5).
final class PlannedReminder {
  PlannedReminder({
    required this.at,
    required this.ring,
    required List<String> slotKeys,
    required List<String> itemNames,
  }) : slotKeys = List.unmodifiable(slotKeys),
       itemNames = List.unmodifiable(itemNames);

  /// UTC delivery instant.
  final DateTime at;

  /// The first delivery rings (alarm / full-screen); follow-ups are ordinary
  /// notifications (decision: escalation).
  final bool ring;
  final List<String> slotKeys;
  final List<String> itemNames;

  /// Stable notification id: minutes since 2026-01-01 UTC, doubled, plus one
  /// for follow-ups, so a ring and a follow-up at one minute never collide.
  int get id => at.difference(_epoch).inMinutes * 2 + (ring ? 0 : 1);

  static final _epoch = DateTime.utc(2026);
}

/// The result of planning: what to schedule, and how far ahead it reaches.
final class ReminderPlan {
  ReminderPlan(List<PlannedReminder> reminders, this.scheduledThrough)
    : reminders = List.unmodifiable(reminders);
  final List<PlannedReminder> reminders;

  /// Every reminder up to this instant is scheduled. Null when nothing was
  /// cut by the cap. Shown to caregivers as "scheduled through" (decision 5).
  final DateTime? scheduledThrough;
}

/// Plans local notifications for unresolved [slots], nearest first, at most
/// [cap] notifications (iOS keeps 64 pending; we use 60). Deliveries in the
/// past are dropped; a slot already in its window still gets its remaining
/// follow-ups (spec 7.2).
ReminderPlan planReminders(
  Iterable<ReminderSlot> slots, {
  required DateTime now,
  int cap = 60,
}) {
  final byInstant = <(DateTime, bool), List<ReminderSlot>>{};
  for (final slot in slots) {
    final limit = ReminderPolicy.deliveryLimit(slot.priority);
    final interval = ReminderPolicy.repeatInterval(slot.priority);
    final snooze = slot.snoozedUntil;
    final snoozed =
        snooze != null &&
        snooze.isAfter(now) &&
        snooze.isBefore(slot.expiresAt);
    if (snoozed) (byInstant[(snooze, true)] ??= []).add(slot);
    for (var k = 0; k < limit; k++) {
      final at = slot.scheduledAt.add(interval * k);
      if (!at.isBefore(slot.expiresAt)) break;
      if (at.isBefore(now)) continue;
      if (snoozed && !at.isAfter(snooze)) continue;
      (byInstant[(at, k == 0)] ??= []).add(slot);
    }
  }
  final keys = byInstant.keys.toList()
    ..sort((a, b) {
      final t = a.$1.compareTo(b.$1);
      return t != 0 ? t : (a.$2 ? 0 : 1) - (b.$2 ? 0 : 1);
    });
  final reminders = <PlannedReminder>[];
  for (final key in keys.take(cap)) {
    final group = byInstant[key]!
      ..sort((a, b) => a.itemName.compareTo(b.itemName));
    reminders.add(
      PlannedReminder(
        at: key.$1,
        ring: key.$2,
        slotKeys: [for (final s in group) s.slotKey],
        itemNames: [for (final s in group) s.itemName],
      ),
    );
  }
  final cut = keys.length > cap;
  return ReminderPlan(
    reminders,
    cut ? keys[cap].$1.subtract(const Duration(minutes: 1)) : null,
  );
}
