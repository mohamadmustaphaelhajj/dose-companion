import 'dose_status.dart';
import 'schedule.dart';

/// Result of the lightweight double-dose check (spec 12, decision 10).
/// It is a calm warning with "OK" and "That's wrong", never a hard block.
final class DoubleDoseWarning {
  const DoubleDoseWarning(this.lastTakenAt);
  final DateTime lastTakenAt;
}

/// Warn when the current slot is already taken, or the item's last effective
/// take was less than half the normal gap ago. Never suggests another dose.
DoubleDoseWarning? doubleDoseCheck({
  required SlotState currentSlot,
  required Schedule schedule,
  required DateTime? lastTakenAt,
  required DateTime now,
}) {
  if (currentSlot.status == DoseStatus.taken) {
    return DoubleDoseWarning(currentSlot.takenAt!);
  }
  final window = schedule.doubleDoseWindow;
  if (lastTakenAt != null &&
      window != null &&
      now.difference(lastTakenAt) < window) {
    return DoubleDoseWarning(lastTakenAt);
  }
  return null;
}
