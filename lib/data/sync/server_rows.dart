import 'package:domain/domain.dart';

import '../local/care_repository.dart';
import '../local/dose_journal.dart';

/// Reads backend rows (Postgres via PostgREST) into domain objects.
abstract final class ServerRows {
  static T _byName<T>(Map<T, String> names, Object? v) =>
      names.entries.firstWhere((x) => x.value == v).key;

  /// Postgres `time` comes back as "08:00:00".
  static LocalTime _time(Object? v) =>
      LocalTime.parse((v! as String).substring(0, 5));

  static DateTime _utc(Object? v) => DateTime.parse(v! as String).toUtc();

  static DoseEvent event(Map<String, Object?> r) => DoseEvent(
    id: r['id']! as String,
    slotKey: r['slot_key']! as String,
    itemId: r['item_id']! as String,
    type: _byName(DoseJournal.typeNames, r['type']),
    occurredAt: _utc(r['occurred_at']),
    recordedAt: _utc(r['recorded_at']),
    deviceId: r['device_id']! as String,
    createdBy: r['created_by']! as String,
    evidence: r['evidence_level'] == null
        ? null
        : _byName(DoseJournal.evidenceNames, r['evidence_level']),
    undoesEventId: r['undoes_event_id'] as String?,
    confirmedEarly: r['confirmed_early'] as bool? ?? false,
    bottleMatched: DoseJournal.bottleMatchedIn(r['verification']),
  );

  static Schedule schedule(Map<String, Object?> r) => Schedule(
    itemId: r['item_id']! as String,
    version: r['version']! as int,
    pattern: _byName(CareRepository.patternNames, r['pattern']),
    timeZone: r['time_zone']! as String,
    effectiveFrom: _utc(r['effective_from']),
    lockedPattern: r['locked_pattern'] as bool? ?? false,
    times: [for (final t in (r['times'] as List? ?? const [])) _time(t)],
    intervalHours: r['interval_hours'] as int?,
    daysOfWeek: {
      for (final d in (r['days_of_week'] as List? ?? const [])) d as int,
    },
    everyNDays: r['every_n_days'] as int?,
    anchorDate: r['anchor_date'] == null
        ? null
        : LocalDate.parse(r['anchor_date']! as String),
    asNeededMinIntervalHours: (r['as_needed_min_interval_hours'] as num?)
        ?.toDouble(),
    asNeededMaxPerDay: r['as_needed_max_per_day'] as int?,
  );

  /// Items with their schedule versions; items without a schedule are left
  /// out.
  static List<PlannedItem> plannedItems(
    List<Map<String, Object?>> items,
    List<Map<String, Object?>> schedules,
  ) => [
    for (final i in items)
      if (schedules.any((s) => s['item_id'] == i['id']))
        PlannedItem(
          itemId: i['id']! as String,
          displayName: i['display_name']! as String,
          archivedAt: i['archived_at'] == null ? null : _utc(i['archived_at']),
          versions: [
            for (final s in schedules)
              if (s['item_id'] == i['id']) schedule(s),
          ],
        ),
  ];
}
