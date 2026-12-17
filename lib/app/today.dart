import 'package:domain/domain.dart';

import '../data/local/care_repository.dart';
import '../data/local/database.dart';
import '../data/local/dose_journal.dart';

/// One row on the Today screen.
final class TodayEntry {
  const TodayEntry({
    required this.slot,
    required this.item,
    required this.planned,
    required this.state,
  });
  final DoseSlot slot;
  final ItemRow item;
  final PlannedItem planned;
  final SlotState state;
}

/// What tapping "Taken" needs first.
sealed class TakeCheck {
  const TakeCheck();
}

/// Record straight away.
final class TakeOk extends TakeCheck {
  const TakeOk();
}

/// Ahead of the scheduled time: ask before recording (spec 5.2).
final class TakeEarly extends TakeCheck {
  const TakeEarly(this.scheduledAt);
  final DateTime scheduledAt;
}

/// Already taken, or the last dose was recent: a calm warning that never
/// blocks (decision 10).
final class TakeRecent extends TakeCheck {
  const TakeRecent(this.lastTakenAt);
  final DateTime lastTakenAt;
}

/// This slot already has a take on this phone; a second one is refused.
final class TakeAlreadyRecorded extends TakeCheck {
  const TakeAlreadyRecorded(this.takenAt);
  final DateTime takenAt;
}

/// Builds the Today list and records doses for this phone's patient.
class TodayService {
  TodayService(this._repo, this._journal);
  final CareRepository _repo;
  final DoseJournal _journal;

  Future<List<TodayEntry>> entries(DateTime now) async {
    final planned = await _repo.plannedItems();
    final rows = await _repo.itemRows();
    final result = <TodayEntry>[];
    for (final (slot, item) in slotsForDay(planned, now)) {
      final events = await _journal.eventsForSlot(slot.key);
      result.add(
        TodayEntry(
          slot: slot,
          item: rows[item.itemId]!,
          planned: item,
          state: SlotState.derive(
            events,
            now: now,
            windowEnd: item.expiresAt(slot),
          ),
        ),
      );
    }
    return result;
  }

  /// Past days' doses, newest day first, for History (spec 10). Each day
  /// lists its slots in time order with their derived status.
  Future<List<(LocalDate, List<TodayEntry>)>> history(
    DateTime now, {
    int days = 14,
  }) async {
    final planned = await _repo.plannedItems();
    final rows = await _repo.itemRows();
    final byDate = <LocalDate, List<TodayEntry>>{};
    for (final item in planned) {
      final zone = item.versions.last.timeZone;
      final today = Zones.dateOf(now, zone);
      for (var d = 1; d <= days; d++) {
        final date = today.addDays(-d);
        for (final slot in item.slotsOn(date)) {
          final events = await _journal.eventsForSlot(slot.key);
          (byDate[date] ??= []).add(
            TodayEntry(
              slot: slot,
              item: rows[item.itemId]!,
              planned: item,
              state: SlotState.derive(
                events,
                now: now,
                windowEnd: item.expiresAt(slot),
              ),
            ),
          );
        }
      }
    }
    final dates = byDate.keys.toList()..sort((a, b) => b.compareTo(a));
    return [
      for (final date in dates)
        (
          date,
          byDate[date]!
            ..sort((a, b) => a.slot.scheduledAt.compareTo(b.slot.scheduledAt)),
        ),
    ];
  }

  /// Unresolved slots from today through [days] days ahead, for local
  /// reminders. Taken, skipped and "not sure" slots get no reminders
  /// (spec 7.2).
  Future<List<ReminderSlot>> reminderSlots(DateTime now, {int days = 7}) async {
    final planned = await _repo.plannedItems();
    final rows = await _repo.itemRows();
    final snoozes = await _repo.snoozes(now);
    final result = <ReminderSlot>[];
    for (final item in planned) {
      final row = rows[item.itemId]!;
      if (row.archivedAt != null) continue;
      final zone = item.versions.last.timeZone;
      final today = Zones.dateOf(now, zone);
      for (var d = 0; d < days; d++) {
        for (final slot in item.slotsOn(today.addDays(d))) {
          final expires = item.expiresAt(slot);
          if (!expires.isAfter(now)) continue;
          final state = SlotState.derive(
            await _journal.eventsForSlot(slot.key),
            now: now,
            windowEnd: expires,
          );
          if (state.status != DoseStatus.pending) continue;
          result.add(
            ReminderSlot(
              slotKey: slot.key,
              itemName: row.displayName,
              scheduledAt: slot.scheduledAt,
              expiresAt: expires,
              priority: Priority.values.byName(row.priority),
              snoozedUntil: snoozes[slot.key],
            ),
          );
        }
      }
    }
    return result;
  }

  /// Medications in use, by name, with their current times.
  Future<List<(ItemRow, List<LocalTime>)>> medications(DateTime now) async {
    final planned = await _repo.plannedItems();
    final rows = await _repo.itemRows();
    final result = <(ItemRow, List<LocalTime>)>[];
    for (final item in planned) {
      final row = rows[item.itemId]!;
      if (row.archivedAt != null) continue;
      result.add((row, item.versions.last.times));
    }
    result.sort((a, b) => a.$1.displayName.compareTo(b.$1.displayName));
    return result;
  }

  /// New daily times. They apply now, unless a dose of this item was already
  /// recorded today: then from tomorrow, so today's dose can't show up twice
  /// under a new time. Returns when the change starts.
  Future<DateTime> changeTimes(
    String itemId,
    List<LocalTime> times,
    DateTime now,
  ) async {
    final item = (await _repo.plannedItems()).firstWhere(
      (p) => p.itemId == itemId,
    );
    final zone = item.versions.last.timeZone;
    final today = Zones.dateOf(now, zone);
    final midnight = Zones.instantOf(today, const LocalTime(0, 0), zone);
    final from = await _journal.hasEventsSince(itemId, midnight)
        ? Zones.instantOf(today.addDays(1), const LocalTime(0, 0), zone)
        : now.toUtc();
    await _repo.changeTimes(itemId, times, from);
    return from;
  }

  /// Stops a medication from now; its history stays.
  Future<void> stop(String itemId, DateTime now) =>
      _repo.archiveItem(itemId, now);

  /// The dose behind a reminder's slot key, or null when the item or slot no
  /// longer exists (for example after a schedule edit).
  Future<TodayEntry?> entryFor(String slotKey, DateTime now) async {
    final parts = slotKey.split('|');
    if (parts.length != 5) return null;
    final LocalDate date;
    try {
      date = LocalDate.parse(parts[2]);
    } on FormatException {
      return null;
    }
    final planned = await _repo.plannedItems();
    final item = planned.where((p) => p.itemId == parts[0]).firstOrNull;
    final row = (await _repo.itemRows())[parts[0]];
    if (item == null || row == null) return null;
    final slot = item.slotsOn(date).where((s) => s.key == slotKey).firstOrNull;
    if (slot == null) return null;
    return TodayEntry(
      slot: slot,
      item: row,
      planned: item,
      state: SlotState.derive(
        await _journal.eventsForSlot(slotKey),
        now: now,
        windowEnd: item.expiresAt(slot),
      ),
    );
  }

  /// "I'm not sure" from a reminder: records `unsure` so reminders stop and
  /// the dose shows as unsure, never as taken (spec 7.2, 5.3). Returns false
  /// when the slot is already resolved or unsure.
  Future<bool> recordUnsure(TodayEntry entry, DateTime now) async {
    if (entry.state.status == DoseStatus.skipped) return false;
    final refusal = checkNewRecord(
      current: entry.state,
      type: DoseEventType.unsure,
      scheduledAt: entry.slot.scheduledAt,
      now: now,
      explicitAction: true,
    );
    if (refusal != null) return false;
    await _record(entry, now, DoseEventType.unsure);
    return true;
  }

  /// "Snooze" from a reminder: the next reminder comes 10 minutes from now,
  /// never past the window end. Returns the new time, or null when the window
  /// ends first or the dose no longer needs reminding.
  Future<DateTime?> snooze(TodayEntry entry, DateTime now) async {
    if (entry.state.status != DoseStatus.pending) return null;
    final until = ReminderPolicy.snooze(
      now.toUtc(),
      entry.planned.expiresAt(entry.slot),
    );
    if (until == null) return null;
    await _repo.setSnooze(entry.slot.key, until);
    return until;
  }

  Future<TakeCheck> checkTake(TodayEntry entry, DateTime now) async {
    if (entry.state.status == DoseStatus.taken) {
      return TakeAlreadyRecorded(entry.state.takenAt!);
    }
    final warning = doubleDoseCheck(
      currentSlot: entry.state,
      schedule: entry.planned.versionOf(entry.slot),
      lastTakenAt: await _journal.lastTakenAt(entry.slot.itemId),
      now: now,
    );
    if (warning != null) return TakeRecent(warning.lastTakenAt);
    if (now.isBefore(entry.slot.scheduledAt)) {
      return TakeEarly(entry.slot.scheduledAt);
    }
    return const TakeOk();
  }

  /// Records a self-reported take. The person has already answered any
  /// early or recent-dose question when [confirmed] is true.
  Future<void> recordTaken(
    TodayEntry entry,
    DateTime now, {
    bool confirmed = false,
  }) async {
    final refusal = checkNewRecord(
      current: entry.state,
      type: DoseEventType.taken,
      scheduledAt: entry.slot.scheduledAt,
      now: now,
      explicitAction: true,
      confirmedEarly: confirmed,
    );
    if (refusal == Refusal.alreadyTaken) {
      throw DuplicateTakeException(entry.slot.key);
    }
    if (refusal != null) throw StateError('Refused: $refusal');
    await _record(
      entry,
      now,
      DoseEventType.taken,
      evidence: EvidenceLevel.selfReported,
      confirmedEarly: now.isBefore(entry.slot.scheduledAt),
    );
  }

  /// Records an intentional skip.
  Future<void> recordSkipped(TodayEntry entry, DateTime now) =>
      _record(entry, now, DoseEventType.skippedIntentionally);

  /// Reverses this slot's latest take with a new journal event.
  Future<void> undoTake(TodayEntry entry, DateTime now) async {
    final takes = entry.state.effectiveTakes;
    if (takes.isEmpty) throw StateError('Nothing to undo.');
    await _record(
      entry,
      now,
      DoseEventType.undone,
      undoesEventId: takes.last.id,
    );
  }

  Future<void> _record(
    TodayEntry entry,
    DateTime now,
    DoseEventType type, {
    EvidenceLevel? evidence,
    String? undoesEventId,
    bool confirmedEarly = false,
  }) async {
    final patient = await _repo.patient();
    if (patient == null) throw StateError('No patient on this phone.');
    final utc = now.toUtc();
    await _journal.recordLocal(
      DoseEvent(
        id: newId(),
        slotKey: entry.slot.key,
        itemId: entry.slot.itemId,
        type: type,
        occurredAt: utc,
        recordedAt: utc,
        deviceId: await _repo.deviceId(),
        createdBy: patient.id,
        evidence: evidence,
        undoesEventId: undoesEventId,
        confirmedEarly: confirmedEarly,
      ),
      patientId: patient.id,
    );
  }
}
