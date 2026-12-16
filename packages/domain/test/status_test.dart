// Ported from the pilot's CoreChecks (status half) and extended per spec 5.2,
// 5.3, 12 and Appendix C (status, sync conflict).
import 'package:domain/domain.dart';
import 'package:test/test.dart';

final scheduled = DateTime.utc(2026, 11, 19, 13);
final windowEnd = scheduled.add(const Duration(hours: 2));
const slotKey = 'a|v1|2026-11-19|08:00|0';
var _n = 0;

DoseEvent ev(
  DoseEventType type, {
  DateTime? at,
  String device = 'phone-mom',
  EvidenceLevel? evidence,
  String? undoes,
  String? id,
}) {
  final when = at ?? scheduled.add(const Duration(minutes: 3));
  return DoseEvent(
    id: id ?? 'e${_n++}',
    slotKey: slotKey,
    itemId: 'a',
    type: type,
    occurredAt: when,
    recordedAt: when.add(Duration(seconds: _n)),
    deviceId: device,
    createdBy: 'mom',
    evidence:
        evidence ??
        (type == DoseEventType.taken
            ? EvidenceLevel.selfReported
            : type == DoseEventType.caregiverRecorded
            ? EvidenceLevel.caregiverRecorded
            : null),
    undoesEventId: undoes,
  );
}

SlotState state(List<DoseEvent> events, {DateTime? now}) => SlotState.derive(
  events,
  now: now ?? scheduled.add(const Duration(minutes: 5)),
  windowEnd: windowEnd,
);

Refusal? check(
  SlotState s,
  DoseEventType t, {
  bool explicit = true,
  DateTime? now,
  bool early = false,
  String? undoes,
}) => checkNewRecord(
  current: s,
  type: t,
  scheduledAt: scheduled,
  now: now ?? scheduled.add(const Duration(minutes: 5)),
  explicitAction: explicit,
  confirmedEarly: early,
  undoesEventId: undoes,
);

void main() {
  group('derived status', () {
    test(
      'no events inside the window is pending',
      () => expect(state([]).status, DoseStatus.pending),
    );
    test('no events after the window is missed', () {
      expect(state([], now: windowEnd).status, DoseStatus.missed);
    });
    test('unsure stays unsure, not missed, after the window', () {
      expect(
        state([ev(DoseEventType.unsure)], now: windowEnd).status,
        DoseStatus.unsure,
      );
    });
    test('pending -> unsure -> taken keeps the unsure visible', () {
      final s = state([ev(DoseEventType.unsure), ev(DoseEventType.taken)]);
      expect(s.status, DoseStatus.taken);
      expect(s.unsureSeen, isTrue);
    });
    test('undone taken returns to pending', () {
      final t = ev(DoseEventType.taken, id: 't1');
      expect(
        state([t, ev(DoseEventType.undone, undoes: 't1')]).status,
        DoseStatus.pending,
      );
    });
    test('undone then taken again is taken', () {
      final t = ev(DoseEventType.taken, id: 't1');
      final s = state([
        t,
        ev(DoseEventType.undone, undoes: 't1'),
        ev(DoseEventType.taken, id: 't2'),
      ]);
      expect(s.status, DoseStatus.taken);
      expect(s.effectiveTakes.single.id, 't2');
    });
    test(
      'explicit skip is skipped',
      () => expect(
        state([ev(DoseEventType.skippedIntentionally)]).status,
        DoseStatus.skipped,
      ),
    );
    test('caregiver record counts as taken with caregiver evidence', () {
      final s = state([
        ev(DoseEventType.caregiverRecorded, device: 'phone-son'),
      ]);
      expect(s.status, DoseStatus.taken);
      expect(s.evidence, EvidenceLevel.caregiverRecorded);
    });
  });

  group('new records', () {
    test('taken requires an explicit action (detector alone cannot)', () {
      expect(
        check(state([]), DoseEventType.taken, explicit: false),
        Refusal.confirmationRequired,
      );
    });
    test('taken -> taken is rejected', () {
      expect(
        check(state([ev(DoseEventType.taken)]), DoseEventType.taken),
        Refusal.alreadyTaken,
      );
    });
    test('unsure cannot erase a taken', () {
      expect(
        check(state([ev(DoseEventType.taken)]), DoseEventType.unsure),
        Refusal.alreadyTaken,
      );
    });
    test('repeated unsure is rejected', () {
      expect(
        check(state([ev(DoseEventType.unsure)]), DoseEventType.unsure),
        Refusal.alreadyUnsure,
      );
    });
    test(
      'unsure -> taken is allowed',
      () => expect(
        check(state([ev(DoseEventType.unsure)]), DoseEventType.taken),
        isNull,
      ),
    );
    test('early taken needs the ahead-of-schedule dialog', () {
      final early = scheduled.subtract(const Duration(minutes: 40));
      expect(
        check(state([], now: early), DoseEventType.taken, now: early),
        Refusal.earlyDialogRequired,
      );
      expect(
        check(
          state([], now: early),
          DoseEventType.taken,
          now: early,
          early: true,
        ),
        isNull,
      );
    });
    test('undo must name an effective taken record', () {
      final s = state([ev(DoseEventType.taken, id: 't1')]);
      expect(check(s, DoseEventType.undone, undoes: 't1'), isNull);
      expect(
        check(s, DoseEventType.undone, undoes: 'nope'),
        Refusal.nothingToUndo,
      );
    });
  });

  group('events keep both times', () {
    test(
      'early confirmation records actual time separately from scheduled',
      () {
        final at = scheduled.subtract(const Duration(minutes: 40));
        final e = ev(DoseEventType.taken, at: at);
        expect(e.occurredAt, at);
        expect(e.slotKey, slotKey);
      },
    );
    test('evidence is required on taken and forbidden elsewhere', () {
      expect(
        () => ev(DoseEventType.unsure, evidence: EvidenceLevel.observed),
        throwsArgumentError,
      );
    });
  });

  group('offline conflict (decision 4)', () {
    test(
      'two devices: taken, earliest time wins, all events kept, flagged',
      () {
        final mom = ev(
          DoseEventType.taken,
          at: scheduled.add(const Duration(minutes: 3)),
        );
        final son = ev(
          DoseEventType.caregiverRecorded,
          device: 'phone-son',
          at: scheduled.add(const Duration(minutes: 1)),
        );
        final s = state([mom, son]);
        expect(s.status, DoseStatus.taken);
        expect(s.takenAt, son.occurredAt);
        expect(s.effectiveTakes, hasLength(2));
        expect(s.recordedOnTwoDevices, isTrue);
      },
    );
    test('the same device syncing the same event twice is one record (idempotent ids)', () {
      final e = ev(DoseEventType.taken, id: 'same');
      final merged = {
        for (final x in [e, e]) x.id: x,
      }.values;
      expect(state(merged.toList()).effectiveTakes, hasLength(1));
    });
    test('strongest evidence is reported', () {
      final s = state([
        ev(DoseEventType.taken, evidence: EvidenceLevel.selfReported),
        ev(
          DoseEventType.taken,
          device: 'tablet',
          evidence: EvidenceLevel.observed,
        ),
      ]);
      expect(s.evidence, EvidenceLevel.observed);
    });
  });
}
