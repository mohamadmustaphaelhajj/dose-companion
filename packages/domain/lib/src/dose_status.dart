import 'dose_event.dart';

/// Derived slot status (spec 5.2). Never stored as a mutable field.
enum DoseStatus { pending, unsure, taken, missed, skipped }

/// A slot's status derived from all of its events.
final class SlotState {
  SlotState._(this.status, this.effectiveTakes, this.unsureSeen);

  /// Derives status from [events] for one slot. [windowEnd] is when an
  /// unresolved slot becomes missed.
  factory SlotState.derive(
    Iterable<DoseEvent> events, {
    required DateTime now,
    required DateTime windowEnd,
  }) {
    final list = [...events]
      ..sort((a, b) => a.recordedAt.compareTo(b.recordedAt));
    final undone = {
      for (final e in list)
        if (e.type == DoseEventType.undone) e.undoesEventId,
    };
    final takes = [
      for (final e in list)
        if (e.recordsTaken && !undone.contains(e.id)) e,
    ]..sort((a, b) => a.occurredAt.compareTo(b.occurredAt));
    final skipped = list.any(
      (e) =>
          e.type == DoseEventType.skippedIntentionally &&
          !undone.contains(e.id),
    );
    final unsure = list.any((e) => e.type == DoseEventType.unsure);
    final status = takes.isNotEmpty
        ? DoseStatus.taken
        : skipped
        ? DoseStatus.skipped
        : unsure
        ? DoseStatus.unsure
        : now.isBefore(windowEnd)
        ? DoseStatus.pending
        : DoseStatus.missed;
    return SlotState._(status, List.unmodifiable(takes), unsure);
  }

  final DoseStatus status;

  /// Taken records not reversed by an undo, earliest first.
  final List<DoseEvent> effectiveTakes;

  /// An earlier "not sure" stays visible after resolution (spec 5.2).
  final bool unsureSeen;

  /// Canonical taken time: the earliest effective record (spec 5.3).
  DateTime? get takenAt =>
      effectiveTakes.isEmpty ? null : effectiveTakes.first.occurredAt;

  /// The bottle's label was matched before a take (spec 8.1, 10.3).
  bool get bottleMatched => effectiveTakes.any((e) => e.bottleMatched);

  /// Strongest evidence among effective takes.
  EvidenceLevel? get evidence => effectiveTakes.isEmpty
      ? null
      : effectiveTakes
            .map((e) => e.evidence!)
            .reduce((a, b) => a.index <= b.index ? a : b);

  /// Two different devices recorded a take: possible double dose. Shown as
  /// "Recorded on two devices" and alerts caregivers (decision 4).
  bool get recordedOnTwoDevices =>
      effectiveTakes.map((e) => e.deviceId).toSet().length > 1;
}

/// Why a requested record was refused.
enum Refusal {
  alreadyTaken,
  alreadyUnsure,
  confirmationRequired,
  earlyDialogRequired,
  nothingToUndo,
}

/// Validates a new local record against the slot's current events (the
/// storage layer also enforces one effective take per slot). Returns null when
/// allowed.
Refusal? checkNewRecord({
  required SlotState current,
  required DoseEventType type,
  required DateTime scheduledAt,
  required DateTime now,
  bool explicitAction = false,
  bool confirmedEarly = false,
  String? undoesEventId,
}) {
  switch (type) {
    case DoseEventType.taken || DoseEventType.caregiverRecorded:
      if (current.status == DoseStatus.taken) return Refusal.alreadyTaken;
      // Taken always needs a person's action, or the gated auto-log path,
      // which the caller reports as explicitAction (spec 11.5).
      if (!explicitAction) return Refusal.confirmationRequired;
      if (now.isBefore(scheduledAt) && !confirmedEarly) {
        return Refusal.earlyDialogRequired;
      }
      return null;
    case DoseEventType.unsure:
      if (current.status == DoseStatus.taken) return Refusal.alreadyTaken;
      if (current.status == DoseStatus.unsure) return Refusal.alreadyUnsure;
      return null;
    case DoseEventType.skippedIntentionally:
      if (current.status == DoseStatus.taken) return Refusal.alreadyTaken;
      if (!explicitAction) return Refusal.confirmationRequired;
      return null;
    case DoseEventType.undone:
      final ok = current.effectiveTakes.any((e) => e.id == undoesEventId);
      return ok ? null : Refusal.nothingToUndo;
  }
}
