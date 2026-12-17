import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';

import 'tables.dart';

part 'database.g.dart';

@DriftDatabase(
  tables: [
    Persons,
    Items,
    Schedules,
    DoseEvents,
    ActiveTakes,
    Outbox,
    LocalSettings,
  ],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase(super.e);

  /// On-device database file. Excluded from backups by the Android manifest.
  /// Shared across isolates, because reminder buttons write from a
  /// background isolate while the app may be open.
  factory AppDatabase.open() => AppDatabase(
    driftDatabase(
      name: 'dose_companion',
      native: const DriftNativeOptions(shareAcrossIsolates: true),
    ),
  );

  @override
  int get schemaVersion => 2;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (m) async {
      await m.createAll();
      for (final sql in _guards) {
        await customStatement(sql);
      }
    },
    onUpgrade: (m, from, to) async {
      if (from < 2) {
        await m.addColumn(items, items.verificationUpdatedAt);
        // 'none' now means the bottle check is off. Before, prescriptions
        // stored 'none' and were checked by their strength anyway.
        await customStatement(_labelExactForPrescriptions);
      }
    },
    beforeOpen: (details) async {
      await customStatement('PRAGMA foreign_keys = ON');
    },
  );

  static const _labelExactForPrescriptions =
      "UPDATE items SET verification_method = 'label_exact' "
      "WHERE kind = 'prescription' AND verification_method = 'none' "
      'AND strength_text IS NOT NULL';

  /// The journal is append-only and items are archived, never deleted.
  static const _guards = [
    'CREATE TRIGGER dose_events_no_update BEFORE UPDATE ON dose_events '
        'BEGIN SELECT RAISE(ABORT, "dose journal is append-only"); END',
    'CREATE TRIGGER dose_events_no_delete BEFORE DELETE ON dose_events '
        'BEGIN SELECT RAISE(ABORT, "dose journal is append-only"); END',
    'CREATE TRIGGER items_no_delete BEFORE DELETE ON items '
        'BEGIN SELECT RAISE(ABORT, "archive items instead of deleting"); END',
    'CREATE INDEX dose_events_by_slot ON dose_events (slot_key, recorded_at)',
    'CREATE INDEX dose_events_by_item ON dose_events (item_id, occurred_at)',
  ];
}
