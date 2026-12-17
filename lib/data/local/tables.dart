// Drift's check() refers to the column being defined.
// ignore_for_file: recursive_getters
import 'package:drift/drift.dart';

/// Local tables mirror spec 5.1. Every row carries `circleId` so the same
/// shape can sync with the backend's row-level security.

@DataClassName('PersonRow')
class Persons extends Table {
  TextColumn get id => text()();
  TextColumn get circleId => text()();
  TextColumn get role =>
      text().check(role.isIn(const ['patient', 'caregiver']))();
  TextColumn get displayName => text().withLength(min: 1, max: 80)();
  TextColumn get language =>
      text().check(language.isIn(const ['en', 'fr', 'ar']))();
  TextColumn get timeZone => text()();
  TextColumn get authUserId => text().nullable()();
  // Meal and bedtime anchors for "with meals" / "at bedtime" (decision 8).
  TextColumn get breakfastTime => text().nullable()();
  TextColumn get lunchTime => text().nullable()();
  TextColumn get dinnerTime => text().nullable()();
  TextColumn get bedtime => text().nullable()();
  DateTimeColumn get createdAt => dateTime()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

@DataClassName('ItemRow')
class Items extends Table {
  TextColumn get id => text()();
  TextColumn get circleId => text()();
  TextColumn get patientId =>
      text().references(Persons, #id, onDelete: KeyAction.restrict)();
  TextColumn get kind => text().check(
    kind.isIn(const ['prescription', 'vitamin', 'supplement', 'other']),
  )();
  TextColumn get displayName => text().withLength(min: 1, max: 120)();
  TextColumn get strengthText => text().withLength(max: 80).nullable()();
  // Decimal kept as text: amounts are never floating point.
  TextColumn get strengthValue => text().nullable()();
  TextColumn get strengthUnit => text()
      .check(
        strengthUnit.isIn(const ['mg', 'mcg', 'g', 'iu', 'ml', '%', 'other']),
      )
      .nullable()();
  TextColumn get form => text()
      .check(form.isIn(const ['tablet', 'capsule', 'liquid', 'other']))
      .nullable()();
  TextColumn get quantityPerDoseText => text().withLength(max: 80).nullable()();
  TextColumn get directionsText => text().withLength(max: 2000).nullable()();
  TextColumn get din => text().nullable()();
  TextColumn get aliases => text().withDefault(const Constant('[]'))();
  TextColumn get verificationMethod => text().check(
    verificationMethod.isIn(const [
      'label_exact',
      'tapped_words',
      'appearance',
      'barcode',
      'custom_label',
      'none',
    ]),
  )();
  TextColumn get verificationParams =>
      text().withDefault(const Constant('{}'))();

  /// When the bottle check was last turned on or off; the later change wins
  /// between phones (spec 8: changeable by patient or caregiver).
  DateTimeColumn get verificationUpdatedAt => dateTime().nullable()();
  TextColumn get source =>
      text().check(source.isIn(const ['bottle', 'blister_pack', 'other']))();
  TextColumn get priority =>
      text().check(priority.isIn(const ['normal', 'important', 'high']))();
  DateTimeColumn get archivedAt => dateTime().nullable()();
  DateTimeColumn get createdAt => dateTime()();
  TextColumn get createdZone => text()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

@DataClassName('ScheduleRow')
class Schedules extends Table {
  TextColumn get id => text()();
  TextColumn get itemId =>
      text().references(Items, #id, onDelete: KeyAction.restrict)();
  IntColumn get version => integer().check(version.isBiggerOrEqualValue(1))();
  TextColumn get pattern => text().check(
    pattern.isIn(const [
      'daily_times',
      'every_n_hours',
      'weekly',
      'every_n_days',
      'as_needed',
    ]),
  )();
  BoolColumn get lockedPattern => boolean()();
  TextColumn get times => text()(); // JSON list of "HH:mm"
  IntColumn get intervalHours => integer().nullable()();
  TextColumn get daysOfWeek => text().withDefault(const Constant('[]'))();
  IntColumn get everyNDays => integer().nullable()();
  TextColumn get anchorDate => text().nullable()();
  RealColumn get asNeededMinIntervalHours => real().nullable()();
  IntColumn get asNeededMaxPerDay => integer().nullable()();
  TextColumn get timeZone => text()();
  DateTimeColumn get effectiveFrom => dateTime()();

  @override
  Set<Column<Object>> get primaryKey => {id};

  @override
  List<Set<Column<Object>>> get uniqueKeys => [
    {itemId, version},
  ];
}

/// Append-only dose journal. Triggers forbid UPDATE and DELETE.
@DataClassName('DoseEventRow')
class DoseEvents extends Table {
  TextColumn get id => text()(); // UUIDv7 from the client
  TextColumn get slotKey => text()();
  TextColumn get itemId =>
      text().references(Items, #id, onDelete: KeyAction.restrict)();
  TextColumn get patientId => text()();
  TextColumn get type => text().check(
    type.isIn(const [
      'taken',
      'unsure',
      'undone',
      'skipped_intentionally',
      'caregiver_recorded',
    ]),
  )();
  DateTimeColumn get occurredAt => dateTime()();
  DateTimeColumn get recordedAt => dateTime()();
  TextColumn get deviceId => text()();
  TextColumn get evidenceLevel => text()
      .check(
        evidenceLevel.isIn(const [
          'observed',
          'manually_matched',
          'self_reported',
          'caregiver_recorded',
        ]),
      )
      .nullable()();
  TextColumn get verification => text().withDefault(const Constant('{}'))();
  TextColumn get note => text().withLength(max: 500).nullable()();
  TextColumn get createdBy => text()();
  TextColumn get undoesEventId =>
      text().nullable().references(DoseEvents, #id)();
  BoolColumn get confirmedEarly =>
      boolean().withDefault(const Constant(false))();

  @override
  Set<Column<Object>> get primaryKey => {id};

  @override
  List<String> get customConstraints => [
    // Taken records, and only they, carry evidence.
    "CHECK ((type IN ('taken','caregiver_recorded')) = (evidence_level IS NOT NULL))",
    "CHECK ((type = 'undone') = (undoes_event_id IS NOT NULL))",
  ];
}

/// One effective take per slot, enforced by the primary key (spec 6.4).
/// A local take inserts here; an undo removes its row. Remote takes from
/// another device are journaled but never displace an existing row, so both
/// survive and the slot is flagged (decision 4).
class ActiveTakes extends Table {
  TextColumn get slotKey => text()();
  TextColumn get eventId => text().references(DoseEvents, #id)();

  @override
  Set<Column<Object>> get primaryKey => {slotKey};
}

/// Events written here but not yet confirmed by the server.
class Outbox extends Table {
  TextColumn get eventId => text().references(DoseEvents, #id)();

  @override
  Set<Column<Object>> get primaryKey => {eventId};
}

/// Small per-install values, such as this device's id.
class LocalSettings extends Table {
  TextColumn get key => text()();
  TextColumn get value => text()();

  @override
  Set<Column<Object>> get primaryKey => {key};
}
