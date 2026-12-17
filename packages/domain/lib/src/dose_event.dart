/// What a journal event says about a slot (spec 5.1). Events are append-only;
/// corrections are new events, never edits.
enum DoseEventType {
  taken,
  unsure,
  undone,
  skippedIntentionally,
  caregiverRecorded,
}

/// How a taken record was established, strongest first (spec 5.4).
enum EvidenceLevel {
  observed,
  manuallyMatched,
  selfReported,
  caregiverRecorded,
}

final class DoseEvent {
  DoseEvent({
    required this.id,
    required this.slotKey,
    required this.itemId,
    required this.type,
    required this.occurredAt,
    required this.recordedAt,
    required this.deviceId,
    required this.createdBy,
    this.evidence,
    this.undoesEventId,
    this.confirmedEarly = false,
    this.bottleMatched = false,
  }) {
    final takesDose =
        type == DoseEventType.taken || type == DoseEventType.caregiverRecorded;
    if (takesDose != (evidence != null)) {
      throw ArgumentError(
        'Taken records, and only they, carry an evidence level.',
      );
    }
    if (type == DoseEventType.caregiverRecorded &&
        evidence != EvidenceLevel.caregiverRecorded) {
      throw ArgumentError('A caregiver record has caregiver evidence.');
    }
    if ((type == DoseEventType.undone) != (undoesEventId != null)) {
      throw ArgumentError('An undo names exactly the record it reverses.');
    }
    if (!occurredAt.isUtc || !recordedAt.isUtc) {
      throw ArgumentError('Times must be UTC.');
    }
  }

  /// Client-generated UUIDv7, so sync upserts are idempotent (spec 5.3).
  final String id;
  final String slotKey;
  final String itemId;
  final DoseEventType type;

  /// When the person took it (UTC); kept separate from the scheduled time.
  final DateTime occurredAt;
  final DateTime recordedAt;
  final String deviceId;
  final String createdBy;
  final EvidenceLevel? evidence;
  final String? undoesEventId;

  /// Set when the ahead-of-schedule dialog was confirmed (spec 5.2).
  final bool confirmedEarly;

  /// The bottle's label was read and matched name and exact strength before
  /// this take (spec 8.1). Taking the pill itself is still self-reported, so
  /// this never raises the evidence level on its own.
  final bool bottleMatched;

  bool get recordsTaken =>
      type == DoseEventType.taken || type == DoseEventType.caregiverRecorded;
}
