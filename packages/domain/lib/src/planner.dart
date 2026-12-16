import 'local_time.dart';
import 'reminder_policy.dart';
import 'schedule.dart';
import 'slot.dart';
import 'zones.dart';

/// An item as the planner sees it: its schedule versions and archive state.
final class PlannedItem {
  PlannedItem({
    required this.itemId,
    required this.displayName,
    required List<Schedule> versions,
    this.archivedAt,
  }) : versions = List<Schedule>.unmodifiable(
         <Schedule>[...versions]..sort((a, b) => a.version - b.version),
       ) {
    if (this.versions.isEmpty) throw ArgumentError('An item needs a schedule.');
    if (this.versions.any((v) => v.itemId != itemId)) {
      throw ArgumentError('Schedule belongs to another item.');
    }
  }

  final String itemId;
  final String displayName;
  final List<Schedule> versions;
  final DateTime? archivedAt;

  /// Slots on [date] in each version's own zone. A version covers slots from
  /// its effectiveFrom up to the next version's; archived items create no
  /// slots at or after archiving, but their history stays (spec 6.6).
  List<DoseSlot> slotsOn(LocalDate date) {
    final result = <DoseSlot>[];
    for (var i = 0; i < versions.length; i++) {
      final until = i + 1 < versions.length
          ? versions[i + 1].effectiveFrom
          : null;
      for (final slot in versions[i].slotsOn(date)) {
        if (until != null && !slot.scheduledAt.isBefore(until)) continue;
        if (archivedAt != null && !slot.scheduledAt.isBefore(archivedAt!)) {
          continue;
        }
        result.add(slot);
      }
    }
    return result;
  }

  Schedule versionOf(DoseSlot slot) =>
      versions.firstWhere((v) => v.version == slot.scheduleVersion);

  /// Window end: the earlier of 2 hours after the slot or the item's next slot
  /// (spec 6.9). Looks at the slot's date and the following day.
  DateTime expiresAt(DoseSlot slot) {
    final later = [
      for (var d = 0; d <= 1; d++)
        ...slotsOn(slot.date.addDays(d)).map((s) => s.scheduledAt),
    ];
    return ReminderPolicy.expiresAt(slot.scheduledAt, later);
  }
}

/// Slots for "today" across items, each item using its own zone's date
/// (spec 6.5 ordering: instant, then item name, then key).
List<(DoseSlot, PlannedItem)> slotsForDay(
  Iterable<PlannedItem> items,
  DateTime now,
) {
  final result = <(DoseSlot, PlannedItem)>[];
  for (final item in items) {
    final zone = _zoneAt(item, now);
    final date = Zones.dateOf(now, zone);
    for (final slot in item.slotsOn(date)) {
      result.add((slot, item));
    }
  }
  result.sort((a, b) {
    final byTime = a.$1.scheduledAt.compareTo(b.$1.scheduledAt);
    if (byTime != 0) return byTime;
    final byName = a.$2.displayName.compareTo(b.$2.displayName);
    return byName != 0 ? byName : a.$1.key.compareTo(b.$1.key);
  });
  return result;
}

String _zoneAt(PlannedItem item, DateTime now) {
  var zone = item.versions.first.timeZone;
  for (final v in item.versions) {
    if (!v.effectiveFrom.isAfter(now)) zone = v.timeZone;
  }
  return zone;
}
