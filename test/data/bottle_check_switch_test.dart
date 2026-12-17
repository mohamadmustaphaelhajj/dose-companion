import 'dart:io';

import 'package:domain/domain.dart';
import 'package:dose_companion/app/today.dart';
import 'package:dose_companion/data/local/care_repository.dart';
import 'package:dose_companion/data/local/database.dart';
import 'package:dose_companion/data/local/dose_journal.dart';
import 'package:dose_companion/data/sync/sync_engine.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers.dart';

DateTime toronto(int day, int hour, [int minute = 0]) =>
    DateTime.utc(2026, 12, day, hour + 5, minute);

// Fictional medications only.
void main() {
  late AppDatabase db;
  late CareRepository repo;
  late FakeRemote remote;
  late SyncEngine engine;

  setUp(() {
    db = memoryDb();
    repo = CareRepository(db);
    remote = FakeRemote();
    engine = SyncEngine(db, repo, DoseJournal(db), remote);
  });
  tearDown(() => db.close());

  Future<LocalPatient> patient() => repo.ensurePatient(
    displayName: 'Me',
    language: 'en',
    timeZone: testZone,
    now: toronto(16, 6),
  );

  Future<ItemRow> row(String id) async => (await repo.itemRows())[id]!;

  Future<String> add(LocalPatient p, NewItem item) =>
      repo.addItem(item, patient: p, now: toronto(16, 6));

  const prescription = NewItem(
    displayName: 'Fictionol',
    strengthText: '2.5 mg',
    times: [LocalTime(8, 0)],
  );

  test('a prescription with a strength starts with its check on', () async {
    final p = await patient();
    final id = await add(p, prescription);
    expect((await row(id)).verificationMethod, 'label_exact');
    expect(canCheckBottle(await row(id)), isTrue);

    await repo.setBottleCheck(id, false, toronto(16, 7));
    final off = await row(id);
    expect(off.verificationMethod, 'none');
    expect(canCheckBottle(off), isFalse);
    // Still identifiable if shown by mistake for another dose.
    expect(bottleCheckPossible(off), isTrue);

    await repo.setBottleCheck(id, true, toronto(16, 8));
    expect((await row(id)).verificationMethod, 'label_exact');
  });

  test('a vitamin keeps its tapped words while its check is off', () async {
    final p = await patient();
    final id = await add(
      p,
      const NewItem(
        displayName: 'Vitamin Example',
        kind: 'vitamin',
        tokens: ['VITAMIN', '1000 IU'],
        times: [LocalTime(8, 0)],
      ),
    );
    await repo.setBottleCheck(id, false, toronto(16, 7));
    expect(canCheckBottle(await row(id)), isFalse);
    expect(tappedTokens(await row(id)), ['VITAMIN', '1000 IU']);
    await repo.setBottleCheck(id, true, toronto(16, 8));
    expect((await row(id)).verificationMethod, 'tapped_words');
  });

  test('nothing to match: no check, and it cannot be turned on', () async {
    final p = await patient();
    final id = await add(
      p,
      const NewItem(displayName: 'Exemplol', times: [LocalTime(8, 0)]),
    );
    expect((await row(id)).verificationMethod, 'none');
    expect(bottleCheckPossible(await row(id)), isFalse);
    expect(
      () => repo.setBottleCheck(id, true, toronto(16, 7)),
      throwsArgumentError,
    );
  });

  group('between phones', () {
    test('a change on this phone reaches the server', () async {
      final p = await patient();
      final id = await add(p, prescription);
      await engine.sync(toronto(16, 6, 1));
      expect(remote.items[id]!['verification_method'], 'label_exact');

      await repo.setBottleCheck(id, false, toronto(16, 7));
      await engine.sync(toronto(16, 7, 1));
      expect(remote.items[id]!['verification_method'], 'none');
      expect(
        DateTime.parse(remote.items[id]!['verification_updated_at']! as String),
        toronto(16, 7),
      );
    });

    test(
      'a later change from the family arrives; an older one does not',
      () async {
        final p = await patient();
        final id = await add(p, prescription);
        await engine.sync(toronto(16, 6, 1));

        await remote.setItemVerification(id, 'none', toronto(16, 9));
        final r = await engine.sync(toronto(16, 9, 1));
        expect(r.ok, isTrue);
        expect((await row(id)).verificationMethod, 'none');
        expect(canCheckBottle(await row(id)), isFalse);

        // Turned back on here later: this phone's change wins and is pushed.
        await repo.setBottleCheck(id, true, toronto(16, 10));
        await engine.sync(toronto(16, 10, 1));
        expect(remote.items[id]!['verification_method'], 'label_exact');

        // An older server value doesn't undo it.
        remote.items[id]!['verification_method'] = 'none';
        remote.items[id]!['verification_updated_at'] = toronto(
          16,
          8,
        ).toIso8601String();
        await engine.sync(toronto(16, 11));
        expect((await row(id)).verificationMethod, 'label_exact');
      },
    );

    test('sub-second server times settle after one sync', () async {
      final p = await patient();
      final id = await add(p, prescription);
      await engine.sync(toronto(16, 6, 1));
      await remote.setItemVerification(
        id,
        'none',
        toronto(16, 9).add(const Duration(milliseconds: 400)),
      );
      expect((await engine.sync(toronto(16, 9, 1))).ok, isTrue);
      expect((await row(id)).verificationMethod, 'none');
      // Equal at whole seconds: nothing pushed back, nothing pulled again.
      final pushes = remote.items[id]!['verification_updated_at'];
      await engine.sync(toronto(16, 9, 2));
      expect(remote.items[id]!['verification_updated_at'], pushes);
    });
  });

  test('upgrading an older database turns prescriptions\' check on', () async {
    final dir = await Directory.systemTemp.createTemp('dose_db');
    addTearDown(() => dir.delete(recursive: true));
    final file = File('${dir.path}/db.sqlite');
    var old = AppDatabase(NativeDatabase(file));
    final oldRepo = CareRepository(old);
    final p = await oldRepo.ensurePatient(
      displayName: 'Me',
      language: 'en',
      timeZone: testZone,
      now: toronto(16, 6),
    );
    final rx = await oldRepo.addItem(
      prescription,
      patient: p,
      now: toronto(16, 6),
    );
    final plain = await oldRepo.addItem(
      const NewItem(displayName: 'Exemplol', times: [LocalTime(8, 0)]),
      patient: p,
      now: toronto(16, 6),
    );
    // Make it look like version 1: no column, prescriptions stored 'none'.
    await old.customStatement("UPDATE items SET verification_method = 'none'");
    // SQLite won't drop a column while these version 1 triggers exist, so
    // drop them, drop the column, and put them back as version 1 had them.
    const guards = {
      'dose_events_no_update':
          'BEFORE UPDATE ON dose_events BEGIN SELECT RAISE(ABORT, '
          '"dose journal is append-only"); END',
      'dose_events_no_delete':
          'BEFORE DELETE ON dose_events BEGIN SELECT RAISE(ABORT, '
          '"dose journal is append-only"); END',
      'items_no_delete':
          'BEFORE DELETE ON items BEGIN SELECT RAISE(ABORT, '
          '"archive items instead of deleting"); END',
    };
    for (final name in guards.keys) {
      await old.customStatement('DROP TRIGGER $name');
    }
    await old.customStatement(
      'ALTER TABLE items DROP COLUMN verification_updated_at',
    );
    for (final MapEntry(:key, :value) in guards.entries) {
      await old.customStatement('CREATE TRIGGER $key $value');
    }
    await old.customStatement('PRAGMA user_version = 1');
    await old.close();

    old = AppDatabase(NativeDatabase(file));
    addTearDown(old.close);
    final rows = await CareRepository(old).itemRows();
    expect(rows[rx]!.verificationMethod, 'label_exact');
    expect(rows[rx]!.verificationUpdatedAt, isNull);
    expect(rows[plain]!.verificationMethod, 'none');
  });
}
