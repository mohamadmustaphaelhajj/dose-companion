import 'local_time.dart';

/// One scheduled occurrence of an item. Derived from a schedule version,
/// never stored as truth (spec 5.1).
final class DoseSlot {
  const DoseSlot({
    required this.itemId,
    required this.scheduleVersion,
    required this.date,
    required this.time,
    required this.scheduledAt,
    this.repeatIndex = 0,
  });

  final String itemId;
  final int scheduleVersion;
  final LocalDate date;
  final LocalTime time;

  /// UTC instant of the slot.
  final DateTime scheduledAt;

  /// Kept in the key format for the repeated daylight-saving hour; always 0
  /// because that hour yields one dose (decision C1).
  final int repeatIndex;

  /// Stable identity: `item|v<version>|<date>|<time>|<repeat>`.
  String get key => '$itemId|v$scheduleVersion|$date|$time|$repeatIndex';

  @override
  bool operator ==(Object other) => other is DoseSlot && other.key == key;

  @override
  int get hashCode => key.hashCode;

  @override
  String toString() => key;
}
