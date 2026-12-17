import 'dart:convert';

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
/// What reading a bottle's label at dose time found (spec 8.1, 10.3).
sealed class BottleResult {
  const BottleResult();
}

/// Name (or alias) and exact strength both found: the right bottle.
final class BottleMatched extends BottleResult {
  const BottleMatched();
}

/// The same medication with another strength: possibly a new prescription.
/// Never accepted and never updates anything silently.
final class BottleDifferentStrength extends BottleResult {
  const BottleDifferentStrength(this.labelStrengths);

  /// The strengths printed on the label, for example `['25 mg']`.
  final List<String> labelStrengths;
}

/// Another of this person's medications, not the one due.
final class BottleOtherItem extends BottleResult {
  const BottleOtherItem(this.item);
  final ItemRow item;
}

/// Not confirmed: unreadable, or not one of this person's medications.
final class BottleNotConfirmed extends BottleResult {
  const BottleNotConfirmed();
}

/// Whether a dose can be checked against its bottle: the check is on and
/// there is something to match: prescriptions with a strength that
/// normalizes, since a name alone could pick the wrong one of two strengths
/// (spec 8.1), and anything with tapped words (spec 9.3).
bool canCheckBottle(ItemRow item) =>
    item.verificationMethod != 'none' && bottleCheckPossible(item);

/// Whether the item has anything to match, so its check could be on.
bool bottleCheckPossible(ItemRow item) =>
    bottleCheckMethod(
      kind: item.kind,
      strengthText: item.strengthText,
      tokens: tappedTokens(item),
    ) !=
    null;

/// The words tapped on this item's bottle at setup, if any (kept while its
/// check is off).
List<String> tappedTokens(ItemRow item) => savedTokens(item.verificationParams);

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

/// An as-needed (PRN) medication on Today: no reminders, just "I took one"
/// with the last time taken shown prominently (spec 12).
final class WhenNeededEntry {
  const WhenNeededEntry({
    required this.item,
    required this.schedule,
    required this.takesToday,
    this.lastTakenAt,
    this.lastTakeId,
  });
  final ItemRow item;
  final Schedule schedule;

  /// Effective takes since local midnight, oldest first.
  final List<DateTime> takesToday;
  final DateTime? lastTakenAt;

  /// The latest effective take, which "Undo" reverses.
  final String? lastTakeId;
}

/// What "I took one" needs first. Warnings never block (decision 10).
sealed class WhenNeededCheck {
  const WhenNeededCheck();
}

final class WhenNeededOk extends WhenNeededCheck {
  const WhenNeededOk();
}

/// Inside the gap printed on the label.
final class WhenNeededTooSoon extends WhenNeededCheck {
  const WhenNeededTooSoon(this.lastTakenAt, this.hoursApart);
  final DateTime lastTakenAt;
  final int hoursApart;
}

/// Today's count already reached the label's daily maximum.
final class WhenNeededDailyMax extends WhenNeededCheck {
  const WhenNeededDailyMax(this.maxPerDay);
  final int maxPerDay;
}

/// Slot key for one as-needed take: unique per take, so the one-take-per-
/// slot rule never blocks a second dose on the same day.
String whenNeededSlotKey(String itemId, String eventId) =>
    '$itemId|prn|$eventId';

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
    // As-needed takes have no slots: list each take at the time it was
    // taken (spec 6.2).
    for (final item in planned) {
      final schedule = item.versions.last;
      if (schedule.pattern != SchedulePattern.asNeeded) continue;
      final zone = schedule.timeZone;
      final today = Zones.dateOf(now, zone);
      final oldest = today.addDays(-days);
      for (final take in _effectiveTakes(
        await _journal.eventsForItem(item.itemId),
      )) {
        final date = Zones.dateOf(take.occurredAt, zone);
        if (!date.isBefore(today) || date.isBefore(oldest)) continue;
        (byDate[date] ??= []).add(
          TodayEntry(
            slot: DoseSlot(
              itemId: item.itemId,
              scheduleVersion: schedule.version,
              date: date,
              time: Zones.timeOf(take.occurredAt, zone),
              scheduledAt: take.occurredAt,
            ),
            item: rows[item.itemId]!,
            planned: item,
            state: SlotState.derive(
              [take],
              now: now,
              windowEnd: take.occurredAt,
            ),
          ),
        );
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

  /// Medications in use, by name, with their latest schedule.
  Future<List<(ItemRow, Schedule)>> medications(DateTime now) async {
    final planned = await _repo.plannedItems();
    final rows = await _repo.itemRows();
    final result = <(ItemRow, Schedule)>[];
    for (final item in planned) {
      final row = rows[item.itemId]!;
      if (row.archivedAt != null) continue;
      result.add((row, item.versions.last));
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

  /// Reads a bottle's label text against the dose due (spec 8.1, 10.3).
  /// Nothing is recorded here: the person still says they took it.
  Future<BottleResult> checkBottle(TodayEntry entry, String labelText) async {
    BottleVerdict verdict(ItemRow item) {
      final tokens = tappedTokens(item);
      if (tokens.isNotEmpty) {
        return LabelMatcher.tappedWords(labelText, tokens)
            ? BottleVerdict.match
            : BottleVerdict.noMatch;
      }
      return LabelMatcher.labelExact(
        labelText,
        name: item.displayName,
        aliases: [for (final a in jsonDecode(item.aliases) as List) '$a'],
        strength: item.strengthText,
      );
    }

    switch (verdict(entry.item)) {
      case BottleVerdict.match:
        return const BottleMatched();
      case BottleVerdict.differentStrength:
        final key = Strength.key(entry.item.strengthText);
        return BottleDifferentStrength(
          LabelMatcher.strengthsIn(labelText).where((s) => s != key).toList()
            ..sort(),
        );
      case BottleVerdict.noMatch:
        final others = (await _repo.itemRows()).values.where(
          (i) =>
              i.id != entry.item.id &&
              i.archivedAt == null &&
              bottleCheckPossible(i),
        );
        for (final other in others) {
          if (verdict(other) == BottleVerdict.match) {
            return BottleOtherItem(other);
          }
        }
        return const BottleNotConfirmed();
    }
  }

  /// Records a self-reported take. The person has already answered any
  /// early or recent-dose question when [confirmed] is true. [bottleMatched]
  /// notes that the label was checked first.
  Future<void> recordTaken(
    TodayEntry entry,
    DateTime now, {
    bool confirmed = false,
    bool bottleMatched = false,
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
      bottleMatched: bottleMatched,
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
    bool bottleMatched = false,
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
        bottleMatched: bottleMatched,
      ),
      patientId: patient.id,
    );
  }

  /// As-needed medications in use, by name, with today's takes.
  Future<List<WhenNeededEntry>> whenNeeded(DateTime now) async {
    final rows = await _repo.itemRows();
    final result = <WhenNeededEntry>[];
    for (final item in await _repo.plannedItems()) {
      final schedule = item.versions.last;
      final row = rows[item.itemId]!;
      if (schedule.pattern != SchedulePattern.asNeeded ||
          row.archivedAt != null) {
        continue;
      }
      final takes = _effectiveTakes(await _journal.eventsForItem(item.itemId));
      final today = Zones.dateOf(now, schedule.timeZone);
      final midnight = Zones.instantOf(
        today,
        const LocalTime(0, 0),
        schedule.timeZone,
      );
      result.add(
        WhenNeededEntry(
          item: row,
          schedule: schedule,
          takesToday: [
            for (final t in takes)
              if (!t.occurredAt.isBefore(midnight)) t.occurredAt,
          ],
          lastTakenAt: takes.lastOrNull?.occurredAt,
          lastTakeId: takes.lastOrNull?.id,
        ),
      );
    }
    result.sort((a, b) => a.item.displayName.compareTo(b.item.displayName));
    return result;
  }

  static List<DoseEvent> _effectiveTakes(List<DoseEvent> events) {
    final undone = {
      for (final e in events)
        if (e.type == DoseEventType.undone) e.undoesEventId,
    };
    return [
      for (final e in events)
        if (e.recordsTaken && !undone.contains(e.id)) e,
    ]..sort((a, b) => a.occurredAt.compareTo(b.occurredAt));
  }

  /// Checks the label's limits, if it printed any. Never suggests a dose.
  WhenNeededCheck checkWhenNeeded(WhenNeededEntry entry, DateTime now) {
    final hours = entry.schedule.asNeededMinIntervalHours;
    final last = entry.lastTakenAt;
    if (hours != null &&
        last != null &&
        now.difference(last) < Duration(minutes: (hours * 60).round())) {
      return WhenNeededTooSoon(last, hours.round());
    }
    final max = entry.schedule.asNeededMaxPerDay;
    if (max != null && entry.takesToday.length >= max) {
      return WhenNeededDailyMax(max);
    }
    return const WhenNeededOk();
  }

  /// Records one as-needed take, now.
  Future<void> recordWhenNeeded(WhenNeededEntry entry, DateTime now) {
    final id = newId();
    return _recordFor(
      itemId: entry.item.id,
      slotKey: whenNeededSlotKey(entry.item.id, id),
      eventId: id,
      now: now,
      type: DoseEventType.taken,
      evidence: EvidenceLevel.selfReported,
    );
  }

  /// Reverses the latest as-needed take.
  Future<void> undoWhenNeeded(WhenNeededEntry entry, DateTime now) {
    final takeId = entry.lastTakeId;
    if (takeId == null) throw StateError('Nothing to undo.');
    return _recordFor(
      itemId: entry.item.id,
      slotKey: whenNeededSlotKey(entry.item.id, takeId),
      eventId: newId(),
      now: now,
      type: DoseEventType.undone,
      undoesEventId: takeId,
    );
  }

  Future<void> _recordFor({
    required String itemId,
    required String slotKey,
    required String eventId,
    required DateTime now,
    required DoseEventType type,
    EvidenceLevel? evidence,
    String? undoesEventId,
  }) async {
    final patient = await _repo.patient();
    if (patient == null) throw StateError('No patient on this phone.');
    final utc = now.toUtc();
    await _journal.recordLocal(
      DoseEvent(
        id: eventId,
        slotKey: slotKey,
        itemId: itemId,
        type: type,
        occurredAt: utc,
        recordedAt: utc,
        deviceId: await _repo.deviceId(),
        createdBy: patient.id,
        evidence: evidence,
        undoesEventId: undoesEventId,
      ),
      patientId: patient.id,
    );
  }
}
