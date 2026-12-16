# Audit of the Android pilot

Date: 2026-12-16. Source audited: `mohamadmustaphaelhajj/dose-companion-pilot` at `b9d89da` (2026-11-26). Status: C1–C4 accepted by the owner on 2026-12-16 as proposed; audit approval is the merge of this PR.

## Summary

The pilot is a small, careful Android/Java app: 13 core classes, 10 app classes, a Python cloud bridge, and 187 automated checks. The rewrite ports its **domain rules and tests**, not its code. All UI, the Mac/USB bridge, and the Android-only platform code are replaced by Flutter + Supabase (spec D1, D2).

Re-run in this audit (cloud container, JDK 21, Python 3): **164 core checks passed, 12 storage checks passed, 11 bridge tests passed.** The 7 emulator and 5 device instrumentation tests were not re-run here (no Android device in this environment); the pilot's docs record them passing on a Samsung SM-G981W on 2026-11-25.

Five places where the pilot's tested behavior **contradicts the new spec** need an owner decision before the Dart port (section 5).

## 1. Repository state

| Repo | Contents | Plan |
| --- | --- | --- |
| `dose-companion-pilot` | Latest pilot, `b9d89da`, 84 files | Untouched; audit reference only |
| `dose-companion` | Older copy of the same pilot, `87e59b2` (2026-11-24), 77 files; lacks the guided-scanning, recovery and workflow-validation work | Becomes the Flutter app. The old Android files are removed in the Phase 0 skeleton PR; they stay in git history and in the pilot repo |

## 2. Core classes (pure Java) — what happens to each

| Class | What it does | Decision | Notes |
| --- | --- | --- | --- |
| `Medication` | Item with name, strength, quantity, 1–8 daily times, priority, zone, created_at, archived. Validates lengths, no duplicate or sub-minute times | **Port behavior, rewrite model** | Splits into `Item` + versioned `Schedule` (spec 5.1). Length limits (name 120, strength 80, quantity 80) carried over |
| `DoseSlot` | Slot identity `med|date|time|zone`; DST gap moves forward | **Rewrite** | New key `item_id + schedule_version + local_date + local_time (+ repeat_index)` (spec 5.1). See conflict C1 |
| `DoseRules` | Slots for today (enrollment cut-off, archive, sort); status transitions PENDING/UNSURE/TAKEN | **Port** | Status becomes derived from append-only events (spec 5.2); adds MISSED, SKIPPED, undone, early-confirm flag |
| `ReminderPolicy` | 2/3/4 deliveries at 30/15/10 min; window = min(2 h, next dose); 10-min snooze capped at window | **Port exactly** | Matches spec 6.9 and 7.2 |
| `ProductLabel` | Name and strength keys: accent folding, decimal comma, trailing zeros, µg=mcg, rejects `2,500 mg`, ratios, zero/negative | **Port exactly** | Core of spec 8.1 strength rules |
| `LabelMatcher` | Dose-time match of saved name+strength in OCR text; unit families; ratio and ingredient-line handling | **Port, then extend** | Needs aliases, fuzzy names and directions-sentence strength (conflicts C2, C3) |
| `LabelStability` | Per-field evidence across frames (3 hits, ≥600 ms, 12 s window, conflict resets, latch on success) | **Port** | Handles curved bottles better than the spec's "N consecutive frames". See C4 |
| `FieldStability` | Live per-field stabilizer for setup scanning | **Port** | Used by guided capture (spec 9.1) |
| `OcrLabelReader` | Blind extraction of name/strength from OCR lines (font size, ignore list incl. French) | **Port into `OnDeviceExtractor`** | Feeds the spec 9.6 schema; add Turkish ignore words |
| `TargetLabelReader` | Searches OCR for the saved identity | **Merge into matcher** | |
| `LabelAgreement` | Compares two independent readers + profile | **Port, keep for cloud path** | Used when the optional cloud extractor runs |
| `LabelDraft` | Merges multi-view drafts, ambiguity stays empty | **Port** | Multi-view setup (spec 9.1, up to 4 views) |
| `ScanSequence` | Name → strength → directions confirm steps; `appendSection` joins wrapped directions | **Port `appendSection`; rewrite flow** | New review screen is one page (spec 9.1 step 5), not three steps |

## 3. App, storage and server

| Part | Decision | What carries over |
| --- | --- | --- |
| `schema*.sql` v1–v3, `DoseStore` | **Rewrite in Drift** | Partial unique index for one TAKEN per slot; FKs with `ON DELETE RESTRICT`; archive not delete; migrations that keep history; tests for each |
| `ReminderEngine`, receivers | **Rewrite** (Flutter + native Android) | Single next-alarm queue; restore on boot, package replace, time set, zone change, exact-alarm permission change; inexact fallback when exact is revoked; private lock-screen version; actions Open / Snooze 10 / Unsure; dismiss pauses that slot |
| `MainActivity`, camera and cloud activities, `LabelOverlay`, `CameraImages` | **Discard** | Behavior only: rotation keeps confirmed fields, true background clears photos and unconfirmed text |
| `CloudScanSession` | **Discard code, keep rules** | Memory-only session; new consent for each retry; no auto-submit after recreation |
| `server/bridge.py` (Mac/USB, OpenAI) | **Discard** (spec D2) | Error taxonomy (exhausted credits, rejected credentials, model access, rate limit, provider unavailable, timeout, unreadable, malformed, incomplete); 10-min duplicate submission guard; `store:false`; no body logging. Moves to the optional `label_extract_cloud` Edge Function |
| `AndroidManifest` | **Rewrite** | `allowBackup=false`, data-extraction rules excluding the DB, `supportsRtl=true`, camera not required |
| `scripts/check.sh` | **Replace** | `dart test` + Drift tests + Supabase pgTAP in CI |
| `docs/*.md` | **Carry forward** | `project-decisions.md` → `docs/decisions.md` with new entries; reminder-testing limits → `docs/testing.md` |

## 4. Test mapping (164 core + 12 storage)

All will be re-expressed as Dart tests. Counts below were measured in this audit.

| Pilot suite | Checks | Dart target | Kept as is | Changes |
| --- | --- | --- | --- | --- |
| CoreChecks (schedule, status) | 21 | `schedule_test`, `status_test` | Sorting, Toronto offset, midnight, enrollment, archive, clock rollback, validation, mixed zones, DST gap | DST overlap (C1); "CV alone cannot mark taken" becomes gated (C5) |
| ReminderChecks | 13 | `reminder_policy_test` | All 13 | None |
| LabelChecks | 43 | `label_matcher_test`, `label_stability_test` | Units, ratios, counts, name boundaries, French supplement, ingredient lines, all stability timing cases | Add aliases, fuzzy and directions cases (C2, C3) |
| AgreementChecks | 34 | `strength_key_test`, `agreement_test`, `ocr_extract_test` | All strength-key and agreement cases | "Brand and generic are not aliases" kept only when no alias is saved |
| FieldStabilityChecks | 9 | `field_stability_test` | All 9 | None |
| TargetReaderChecks | 12 | `label_matcher_test` | 10 | "Similar spelling not a match" (C3); "directions strength not inferred" (C2) |
| ScanSequenceChecks | 18 | `directions_join_test` | `appendSection` cases (4) | Step-flow checks rewritten for the one-page review |
| LabelDraftChecks | 14 | `draft_merge_test` | All 14 | None |
| check_storage.py | 12 | Drift storage tests | Uniqueness, FK, archive, reopen, upgrade | Resource-XML check dropped |

New Dart tests required by Appendix C that the pilot never had: events/undone/skipped, conflict merge, idempotent upsert, freshness, pattern parser EN/FR/TR, spacing constraint, token matching, `every_n_days`, half-gap double-dose warning, i18n/RTL, RLS and invite codes.

## 5. Conflicts between pilot behavior and the spec

Owner decision (2026-12-16): all four proposals below are accepted as written. Appendix C's "fall-back repeated hour yields two distinct slots" is superseded by C1.

**C1. Daylight-saving "fall back" hour.** On the night clocks go back, 1:30 AM happens twice. The pilot creates **one** dose (tested). Spec 6.2 says each date+time has one identity, but Appendix C says the repeated hour yields **two** distinct slots. Two slots would ring twice and could invite a double dose. *Proposal:* one dose at the first 1:30; keep `repeat_index` only as part of the key format. Edit Appendix C.

**C2. Strength printed only inside the directions.** The pilot deliberately ignores a strength inside a directions sentence ("Take 1 tablet 25 mg daily" → strength not found), to avoid picking up a dose amount as the product strength. Spec 8.1 requires finding it. *Proposal:* at setup, offer it as a flagged suggestion the user must confirm; at dose time, accept it only when the saved strength matches exactly and no other strength appears in frame.

**C3. Name matching strictness.** The pilot requires the exact name tokens ("Loniton" ≠ "Loniten"; brand ≠ generic). Spec 8.1 asks for fuzzy, alias-aware matching. *Proposal:* aliases are explicit and user-confirmed at setup; fuzziness allows at most 1 character difference for names of 6+ letters and never for numbers; strength stays exact. Lookalike drug names with the same strength would therefore still need different strengths or a tapped word to be told apart.

**C4. Stable-frames rule.** Pilot: 3 readings over ≥600 ms within 12 s, collected per field, so name and strength may be seen in different frames as a curved bottle turns. Spec: "N consecutive agreeing frames (default 2)". *Proposal:* keep the pilot's per-field evidence model, make the hit count configurable (2–3) and choose the default from Phase 3 latency measurements.

**C5. Detector writing a taken record.** The pilot rule "a detector alone never writes a taken record" is relaxed by spec 11.5 behind the auto-log gate. Already decided in the spec; recorded here so it lands in `docs/decisions.md`.

## 6. Things the pilot learned that the new build must keep

- Android: force-stop cancels alarms until reopen; reboot restore happens after first unlock (measured ~3 min on emulator); exact-alarm revocation cancels pending alarms; Do Not Disturb and battery settings can delay or silence. These go in `docs/testing.md` and the caregiver device-health checklist.
- One OS alarm pointing at the next queue entry plus a 12-hour maintenance tick was reliable in the pilot's tests.
- Duplicate-taken must be refused at the database, not only in UI.
- Privacy: no backups, no raw OCR, no photos, notifications private on the lock screen.

## 7. Not tested in this audit

Android instrumentation tests, real-bottle OCR and physical-device reminders were not re-run (no device here). Results above for those come from the pilot's own docs.
