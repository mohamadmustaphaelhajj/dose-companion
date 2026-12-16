import 'priority.dart';

/// Bounded reminders about an unresolved dose slot.
///
/// Ported from the pilot's `ReminderPolicy` (spec 6.9 and 7.2). Reminders are
/// about an unresolved record and never suggest taking another dose.
abstract final class ReminderPolicy {
  /// Maximum deliveries per slot: high 4, important 3, normal 2.
  static int deliveryLimit(Priority priority) => switch (priority) {
    Priority.high => 4,
    Priority.important => 3,
    Priority.normal => 2,
  };

  /// Minutes between repeated deliveries: high 10, important 15, normal 30.
  static Duration repeatInterval(Priority priority) => switch (priority) {
    Priority.high => const Duration(minutes: 10),
    Priority.important => const Duration(minutes: 15),
    Priority.normal => const Duration(minutes: 30),
  };

  /// Snooze length.
  static const snoozeLength = Duration(minutes: 10);

  /// Reminder window length when no later dose of the same item comes first.
  static const windowLength = Duration(hours: 2);

  /// The window ends at the earlier of two hours after [scheduledAt] or the
  /// next scheduled instant of the same item. [laterSlots] are the item's
  /// scheduled instants (any order); only those after [scheduledAt] count.
  static DateTime expiresAt(
    DateTime scheduledAt,
    Iterable<DateTime> laterSlots,
  ) {
    var expires = scheduledAt.add(windowLength);
    for (final next in laterSlots) {
      if (next.isAfter(scheduledAt) && next.isBefore(expires)) expires = next;
    }
    return expires;
  }

  /// Next delivery after [delivered] deliveries, or null when the limit is
  /// reached or the next delivery would fall at or after [expires].
  static DateTime? afterDelivery(
    Priority priority,
    int delivered,
    DateTime now,
    DateTime expires,
  ) {
    if (delivered >= deliveryLimit(priority)) return null;
    final next = now.add(repeatInterval(priority));
    return next.isBefore(expires) ? next : null;
  }

  /// Snoozed delivery time, or null when it would cross the window end.
  static DateTime? snooze(DateTime now, DateTime expires) {
    final next = now.add(snoozeLength);
    return next.isBefore(expires) ? next : null;
  }
}
