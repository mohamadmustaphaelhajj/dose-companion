import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_timezone/flutter_timezone.dart';

import '../data/local/care_repository.dart';
import '../data/local/database.dart';
import '../data/local/dose_journal.dart';
import 'today.dart';

/// The on-device database. Tests override this with an in-memory one.
final databaseProvider = Provider<AppDatabase>((ref) {
  final db = AppDatabase.open();
  ref.onDispose(db.close);
  return db;
});

final repositoryProvider = Provider<CareRepository>(
  (ref) => CareRepository(ref.watch(databaseProvider)),
);

final journalProvider = Provider<DoseJournal>(
  (ref) => DoseJournal(ref.watch(databaseProvider)),
);

final todayServiceProvider = Provider<TodayService>(
  (ref) =>
      TodayService(ref.watch(repositoryProvider), ref.watch(journalProvider)),
);

/// Current time. Tests override this to control the clock.
final clockProvider = Provider<DateTime Function()>((ref) => DateTime.now);

/// The device's IANA time zone, used for a new patient's schedules.
final deviceZoneProvider = Provider<Future<String> Function()>(
  (ref) =>
      () async => (await FlutterTimezone.getLocalTimezone()).identifier,
);

/// Today's rows. Invalidate after any write.
final todayProvider = FutureProvider<List<TodayEntry>>((ref) {
  return ref.watch(todayServiceProvider).entries(ref.watch(clockProvider)());
});
