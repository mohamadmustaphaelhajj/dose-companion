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
  int get schemaVersion => 1;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (m) async {
      await m.createAll();
      for (final sql in _guards) {
        await customStatement(sql);
      }
    },
    beforeOpen: (details) async {
      await customStatement('PRAGMA foreign_keys = ON');
    },
  );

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
