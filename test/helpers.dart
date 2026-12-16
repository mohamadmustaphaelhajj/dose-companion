import 'package:dose_companion/app/providers.dart';
import 'package:dose_companion/data/local/database.dart';
import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_riverpod/misc.dart' show Override;

const testZone = 'America/Toronto';

/// A controllable clock for tests.
class TestClock {
  TestClock(this.now);
  DateTime now;
  DateTime call() => now;
}

AppDatabase memoryDb() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  return AppDatabase(NativeDatabase.memory());
}

List<Override> testOverrides(AppDatabase db, TestClock clock) => [
  databaseProvider.overrideWithValue(db),
  clockProvider.overrideWithValue(clock.call),
  deviceZoneProvider.overrideWithValue(() async => testZone),
];
