import 'dart:convert';

import 'package:domain/domain.dart';
import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import 'database.dart';

const _uuid = Uuid();

/// Client-generated UUIDv7 (time-ordered), so sync upserts are idempotent.
String newId() => _uuid.v7();

/// The patient whose medications this phone manages, and their circle.
final class LocalPatient {
  const LocalPatient({
    required this.id,
    required this.circleId,
    required this.timeZone,
  });
  final String id;
  final String circleId;
  final String timeZone;
}

/// How often a medication is taken, as chosen when adding it (spec 6.2).
final class Repeat {
  const Repeat.daily()
    : pattern = SchedulePattern.dailyTimes,
      daysOfWeek = const {},
      everyNDays = null,
      intervalHours = null,
      minHoursApart = null,
      maxPerDay = null;

  /// Every [hours] hours around the clock, from a first time (labels such as
  /// "every 8 hours"). [hours] must divide 24.
  const Repeat.everyNHours(int hours)
    : pattern = SchedulePattern.everyNHours,
      daysOfWeek = const {},
      everyNDays = null,
      intervalHours = hours,
      minHoursApart = null,
      maxPerDay = null;

  /// ISO weekdays, Monday = 1.
  const Repeat.weekdays(this.daysOfWeek)
    : pattern = SchedulePattern.weekly,
      everyNDays = null,
      intervalHours = null,
      minHoursApart = null,
      maxPerDay = null;

  const Repeat.everyNDays(int n)
    : pattern = SchedulePattern.everyNDays,
      daysOfWeek = const {},
      everyNDays = n,
      intervalHours = null,
      minHoursApart = null,
      maxPerDay = null;

  /// Only when needed (PRN): no reminders. Limits are kept only when the
  /// label prints them (spec 6.2).
  const Repeat.asNeeded({this.minHoursApart, this.maxPerDay})
    : pattern = SchedulePattern.asNeeded,
      daysOfWeek = const {},
      everyNDays = null,
      intervalHours = null;

  final SchedulePattern pattern;
  final Set<int> daysOfWeek;
  final int? everyNDays;
  final int? intervalHours;
  final int? minHoursApart;
  final int? maxPerDay;

  /// The first version of a schedule with these [times]. Every-N-days
  /// counts from today if a time is still ahead today, else from tomorrow,
  /// so the first dose is never skipped by when it was entered.
  Schedule firstSchedule({
    required String itemId,
    required String timeZone,
    required DateTime now,
    required List<LocalTime> times,
    bool locked = false,
  }) {
    LocalDate? anchor;
    if (pattern == SchedulePattern.everyNDays) {
      final today = Zones.dateOf(now, timeZone);
      final aheadToday = times.any(
        (t) => Zones.instantOf(today, t, timeZone).isAfter(now),
      );
      anchor = aheadToday ? today : today.addDays(1);
    }
    return Schedule(
      itemId: itemId,
      version: 1,
      pattern: pattern,
      timeZone: timeZone,
      effectiveFrom: now.toUtc(),
      lockedPattern: locked,
      times: times,
      intervalHours: intervalHours,
      daysOfWeek: daysOfWeek,
      everyNDays: everyNDays,
      anchorDate: anchor,
      asNeededMinIntervalHours: minHoursApart?.toDouble(),
      asNeededMaxPerDay: maxPerDay,
    );
  }
}

/// A medication entered by hand, with fixed times on the days [repeat]
/// chooses.
final class NewItem {
  const NewItem({
    required this.displayName,
    required this.times,
    this.strengthText,
    this.kind = 'prescription',
    this.repeat = const Repeat.daily(),
    this.priority = Priority.normal,
    this.directionsText,
    this.din,
    this.lockedPattern = false,
    this.tokens = const [],
    this.aliases = const [],
  });
  final String displayName;
  final String? strengthText;
  final String kind;
  final List<LocalTime> times;
  final Repeat repeat;

  /// Reminder cadence only, never dose amounts (spec 7.2).
  final Priority priority;

  /// The label's directions exactly as confirmed (spec 9.1 step 7).
  final String? directionsText;

  /// Canadian Drug Identification Number from the label, 8 digits.
  final String? din;

  /// How often comes from the confirmed label: the number of doses and their
  /// spacing can't be changed later, only the times within it (spec 6.8).
  final bool lockedPattern;

  /// Words the person tapped on a vitamin or supplement bottle; at dose time
  /// the bottle check looks for them (spec 9.2, 9.3).
  final List<String> tokens;

  /// Other names for the same medication, such as the brand and generic
  /// names from a DIN lookup, so the bottle check finds either (spec 8.1).
  final List<String> aliases;

  /// Stored `verification_method`: the bottle check is on whenever there
  /// is something to match.
  String get verificationMethod =>
      bottleCheckMethod(
        kind: kind,
        strengthText: strengthText,
        tokens: tokens,
      ) ??
      'none';

  /// Stored `verification_params`.
  Map<String, Object?> get verificationParams =>
      tokens.isEmpty ? const {} : {'tokens': tokens};
}

/// The `verification_method` for an item whose bottle check is on (spec 8):
/// the tapped words when there are any, otherwise the label's name and exact
/// strength for a prescription whose strength can be compared. Null when
/// there is nothing to match, so the check can't be turned on.
String? bottleCheckMethod({
  required String kind,
  String? strengthText,
  required List<String> tokens,
}) {
  if (tokens.isNotEmpty) return 'tapped_words';
  if (kind == 'prescription' && Strength.key(strengthText).isNotEmpty) {
    return 'label_exact';
  }
  return null;
}

/// The words tapped on a bottle at setup, from stored
/// `verification_params`, kept even while the check is off.
List<String> savedTokens(String verificationParams) {
  final params = jsonDecode(verificationParams);
  final tokens = params is Map ? params['tokens'] : null;
  return tokens is List ? [for (final t in tokens) '$t'] : const [];
}

/// Items, schedules and the local patient (spec 5.1). Items are archived,
/// never deleted; schedule edits add versions.
class CareRepository {
  CareRepository(this._db);
  final AppDatabase _db;

  /// This install's device id, created once.
  Future<String> deviceId() async {
    final row = await (_db.select(
      _db.localSettings,
    )..where((s) => s.key.equals('device_id'))).getSingleOrNull();
    if (row != null) return row.value;
    final id = newId();
    await _db
        .into(_db.localSettings)
        .insert(LocalSettingsCompanion.insert(key: 'device_id', value: id));
    return id;
  }

  /// A small per-install value, such as the chosen language.
  Future<String?> setting(String key) async => (await (_db.select(
    _db.localSettings,
  )..where((s) => s.key.equals(key))).getSingleOrNull())?.value;

  Future<void> putSetting(String key, String value) => _db
      .into(_db.localSettings)
      .insertOnConflictUpdate(
        LocalSettingsCompanion.insert(key: key, value: value),
      );

  static const _snoozePrefix = 'snooze:';

  /// Remembers that reminders for [slotKey] wait until [until] (spec 7.2).
  /// Kept on the phone only; it changes when reminders arrive, not the record.
  Future<void> setSnooze(String slotKey, DateTime until) => _db
      .into(_db.localSettings)
      .insertOnConflictUpdate(
        LocalSettingsCompanion.insert(
          key: '$_snoozePrefix$slotKey',
          value: until.toUtc().toIso8601String(),
        ),
      );

  /// Snoozes that end after [now], by slot key. Older ones are removed.
  Future<Map<String, DateTime>> snoozes(DateTime now) async {
    final rows = await (_db.select(
      _db.localSettings,
    )..where((s) => s.key.like('$_snoozePrefix%'))).get();
    final result = <String, DateTime>{};
    final stale = <String>[];
    for (final row in rows) {
      final until = DateTime.tryParse(row.value);
      if (until == null || !until.isAfter(now)) {
        stale.add(row.key);
      } else {
        result[row.key.substring(_snoozePrefix.length)] = until;
      }
    }
    if (stale.isNotEmpty) {
      await (_db.delete(
        _db.localSettings,
      )..where((s) => s.key.isIn(stale))).go();
    }
    return result;
  }

  Future<LocalPatient?> patient() async {
    final row = await (_db.select(
      _db.persons,
    )..where((p) => p.role.equals('patient'))).getSingleOrNull();
    return row == null
        ? null
        : LocalPatient(
            id: row.id,
            circleId: row.circleId,
            timeZone: row.timeZone,
          );
  }

  /// The patient's name as family sees it.
  Future<String?> patientName() async => (await (_db.select(
    _db.persons,
  )..where((p) => p.role.equals('patient'))).getSingleOrNull())?.displayName;

  /// Sets the name family members see. Synced to the server.
  Future<void> renamePatient(String name) {
    final trimmed = name.trim();
    if (trimmed.isEmpty || trimmed.length > 80) {
      throw ArgumentError.value(name, 'name');
    }
    return (_db.update(_db.persons)..where((p) => p.role.equals('patient')))
        .write(PersonsCompanion(displayName: Value(trimmed)));
  }

  /// Creates the phone's patient on first use (single-phone mode; joining a
  /// caregiver circle comes with sync).
  Future<LocalPatient> ensurePatient({
    required String displayName,
    required String language,
    required String timeZone,
    required DateTime now,
  }) async {
    final existing = await patient();
    if (existing != null) return existing;
    if (!Zones.isValid(timeZone)) {
      throw ArgumentError.value(timeZone, 'timeZone');
    }
    final p = LocalPatient(id: newId(), circleId: newId(), timeZone: timeZone);
    await _db
        .into(_db.persons)
        .insert(
          PersonsCompanion.insert(
            id: p.id,
            circleId: p.circleId,
            role: 'patient',
            displayName: displayName,
            language: language,
            timeZone: timeZone,
            createdAt: now,
          ),
        );
    return p;
  }

  /// Saves an item and its first schedule version. The schedule is validated
  /// by the domain rules first; invalid input throws [ArgumentError].
  Future<String> addItem(
    NewItem item, {
    required LocalPatient patient,
    required DateTime now,
  }) async {
    final name = item.displayName.trim();
    if (name.isEmpty) throw ArgumentError('A name is required.');
    final strength = item.strengthText?.trim();
    final itemId = newId();
    final schedule = item.repeat.firstSchedule(
      itemId: itemId,
      timeZone: patient.timeZone,
      now: now,
      times: item.times,
      locked: item.lockedPattern,
    );
    await _db.transaction(() async {
      await _db
          .into(_db.items)
          .insert(
            ItemsCompanion.insert(
              id: itemId,
              circleId: patient.circleId,
              patientId: patient.id,
              kind: item.kind,
              displayName: name,
              strengthText: Value(
                strength == null || strength.isEmpty ? null : strength,
              ),
              aliases: Value(jsonEncode(item.aliases)),
              verificationMethod: item.verificationMethod,
              verificationParams: Value(jsonEncode(item.verificationParams)),
              source: 'other',
              priority: item.priority.name,
              directionsText: Value(item.directionsText),
              din: Value(item.din),
              createdAt: now,
              createdZone: patient.timeZone,
            ),
          );
      await _db.into(_db.schedules).insert(_scheduleRow(schedule));
    });
    return itemId;
  }

  /// Adds a schedule version with new times, in effect from
  /// [effectiveFrom]. How often and on which days stay the same. Earlier
  /// doses keep the version they came from. A label-locked schedule keeps its
  /// number of doses and spacing; anything else throws [ArgumentError].
  Future<void> changeTimes(
    String itemId,
    List<LocalTime> times,
    DateTime effectiveFrom,
  ) async {
    final versions =
        await (_db.select(_db.schedules)
              ..where((s) => s.itemId.equals(itemId))
              ..orderBy([(s) => OrderingTerm.desc(s.version)]))
            .get();
    final latest = _schedule(versions.first);
    if (latest.lockedPattern &&
        (times.length != latest.times.length ||
            latest.spacingViolation(times) != null)) {
      throw ArgumentError('The label sets how often; only times can move.');
    }
    final schedule = Schedule(
      itemId: itemId,
      version: latest.version + 1,
      pattern: latest.pattern,
      timeZone: latest.timeZone,
      effectiveFrom: effectiveFrom.toUtc(),
      lockedPattern: latest.lockedPattern,
      times: times,
      intervalHours: latest.intervalHours,
      daysOfWeek: latest.daysOfWeek,
      everyNDays: latest.everyNDays,
      anchorDate: latest.anchorDate,
      asNeededMinIntervalHours: latest.asNeededMinIntervalHours,
      asNeededMaxPerDay: latest.asNeededMaxPerDay,
    );
    await _db.into(_db.schedules).insert(_scheduleRow(schedule));
  }

  /// Turns an item's dose-time bottle check on or off (spec 8). Tapped
  /// words stay saved while it is off. Turning on an item with nothing to
  /// match throws [ArgumentError].
  Future<void> setBottleCheck(String itemId, bool on, DateTime now) async {
    final item = await (_db.select(
      _db.items,
    )..where((i) => i.id.equals(itemId))).getSingle();
    final method = on
        ? bottleCheckMethod(
            kind: item.kind,
            strengthText: item.strengthText,
            tokens: savedTokens(item.verificationParams),
          )
        : 'none';
    if (method == null) throw ArgumentError('Nothing on the label to match.');
    await (_db.update(_db.items)..where((i) => i.id.equals(itemId))).write(
      ItemsCompanion(
        verificationMethod: Value(method),
        verificationUpdatedAt: Value(now.toUtc()),
      ),
    );
  }

  /// Archives an item: no new slots from [now]; history stays (spec 6.6).
  Future<void> archiveItem(String itemId, DateTime now) =>
      (_db.update(_db.items)..where((i) => i.id.equals(itemId))).write(
        ItemsCompanion(archivedAt: Value(now.toUtc())),
      );

  /// Every item with all its schedule versions, for the planner.
  Future<List<PlannedItem>> plannedItems() async {
    final items = await _db.select(_db.items).get();
    final schedules = await _db.select(_db.schedules).get();
    return [
      for (final i in items)
        PlannedItem(
          itemId: i.id,
          displayName: i.displayName,
          archivedAt: i.archivedAt?.toUtc(),
          versions: [
            for (final s in schedules)
              if (s.itemId == i.id) _schedule(s),
          ],
        ),
    ];
  }

  /// Display details for items, by id.
  Future<Map<String, ItemRow>> itemRows() async => {
    for (final i in await _db.select(_db.items).get()) i.id: i,
  };

  /// Stored and server spellings of schedule patterns.
  static const patternNames = {
    SchedulePattern.dailyTimes: 'daily_times',
    SchedulePattern.everyNHours: 'every_n_hours',
    SchedulePattern.weekly: 'weekly',
    SchedulePattern.everyNDays: 'every_n_days',
    SchedulePattern.asNeeded: 'as_needed',
  };

  SchedulesCompanion _scheduleRow(Schedule s) => SchedulesCompanion.insert(
    id: newId(),
    itemId: s.itemId,
    version: s.version,
    pattern: patternNames[s.pattern]!,
    lockedPattern: s.lockedPattern,
    times: jsonEncode([for (final t in s.times) t.toString()]),
    intervalHours: Value(s.intervalHours),
    daysOfWeek: Value(jsonEncode(s.daysOfWeek.toList()..sort())),
    everyNDays: Value(s.everyNDays),
    anchorDate: Value(s.anchorDate?.toString()),
    asNeededMinIntervalHours: Value(s.asNeededMinIntervalHours),
    asNeededMaxPerDay: Value(s.asNeededMaxPerDay),
    timeZone: s.timeZone,
    effectiveFrom: s.effectiveFrom,
  );

  Schedule _schedule(ScheduleRow r) => Schedule(
    itemId: r.itemId,
    version: r.version,
    pattern: patternNames.entries.firstWhere((e) => e.value == r.pattern).key,
    timeZone: r.timeZone,
    effectiveFrom: r.effectiveFrom.toUtc(),
    lockedPattern: r.lockedPattern,
    times: [
      for (final t in jsonDecode(r.times) as List) LocalTime.parse(t as String),
    ],
    intervalHours: r.intervalHours,
    daysOfWeek: {for (final d in jsonDecode(r.daysOfWeek) as List) d as int},
    everyNDays: r.everyNDays,
    anchorDate: r.anchorDate == null ? null : LocalDate.parse(r.anchorDate!),
    asNeededMinIntervalHours: r.asNeededMinIntervalHours,
    asNeededMaxPerDay: r.asNeededMaxPerDay,
  );
}
