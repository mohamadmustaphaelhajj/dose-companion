# Testing

## Run locally

```sh
cd packages/domain && dart test      # domain rules, no Flutter
flutter test                         # app widget tests (EN/FR/AR, RTL, 200% text)
flutter analyze && dart format --set-exit-if-changed lib test packages
```

Backend security tests: run `supabase/tests/rls_and_invites_test.sql` as one script against a Supabase project (SQL editor or `psql`). It creates fictional users, runs every check, and ends by raising `ALL BACKEND TESTS PASSED (rolled back)`, so nothing is kept. Any failure raises `FAILED: <check>`.

CI runs the same on every push, plus gitleaks and an Android debug build.

## Status

| Date | What ran | Result | Where |
| --- | --- | --- | --- |
| 2026-12-16 | Domain: reminder policy (13 ported checks) and strength normalization/traps | 44 passed | Cloud container, Dart 3.14 |
| 2026-12-16 | Domain: schedules (daily, every N hours/days, weekly, as-needed), DST gap/overlap, versions, locked spacing, windows, status derivation, record checks, offline conflicts, double-dose guard | 104 passed in total | Cloud container, Dart 3.14 |
| 2026-12-16 | Local database (Drift/SQLite): one take per dose enforced by storage, append-only journal triggers, archive-not-delete, constraints, undo, idempotent sync merge, two-device conflict kept, outbox, reopen persistence | 18 passed | Cloud container, in-memory and file SQLite |
| 2026-12-16 | Today and Add medication: patient set-up, item + schedule saved and read back, Today order and status (due, missed after 2 h, skipped, archived), take / refuse second take / undo / take again, early-take question, recent-dose warning that can proceed; widget flows for add, take, undo, early cancel/confirm, required name, Arabic RTL at 200% text | 37 app tests passed in total | Cloud container, Flutter 3.50.3 |
| 2026-12-16 | Backend (Supabase, Postgres 17): invite code format and hash-only storage, patient and caregiver redeem, single use, case-insensitive codes, outsider cannot read or write any table or create invites, patient cannot write caregiver records, append-only journal (no update/delete), two-device takes both kept, removal revokes access at once, expired codes refused, 5-failure throttle | All passed, rolled back | Live project, ca-central-1 |
| 2026-12-16 | App: language switching EN/FR/AR, RTL, 200% text scale, device-language default | 5 passed | Cloud container, Flutter 3.50.3 |
| 2026-12-17 | Reminder buttons: snooze rings again 10 min later without crossing the window end, earlier follow-ups wait, later ones stay, old snoozes cleaned up; "I'm not sure" records unsure (never taken) for every dose in a grouped reminder, stops its reminders, ignores taken or stale doses; foreground button handling in the app | 116 domain + 53 app tests passed | Cloud container, Flutter 3.50.3 |
| 2026-12-17 | Battery card: shown only after notifications and alarms work, asks once, disappears when allowed, re-checked when returning to the app | 56 app tests passed in total | Cloud container, Flutter 3.50.3 |

Not yet tested: anything on a phone, including reminder buttons tapped while the app is closed (they run in a background isolate). Device and manual acceptance checks start with the first installable builds.

## Known Android reminder limits (from the pilot)

Force-stopping the app cancels alarms until it is reopened; swiping from Recents does not. Reboot restoration happens after the first unlock (about 3 minutes observed on an emulator). Revoking exact-alarm access cancels pending exact alarms; reopening reconciles. Do Not Disturb, battery restrictions and manufacturer settings can delay or silence alarms.
