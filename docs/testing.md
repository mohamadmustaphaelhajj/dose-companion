# Testing

## Run locally

```sh
cd packages/domain && dart test      # domain rules, no Flutter
flutter test                         # app widget tests (EN/FR/AR, RTL, 200% text)
flutter analyze && dart format --set-exit-if-changed lib test packages
```

CI runs the same on every push, plus gitleaks and an Android debug build.

## Status

| Date | What ran | Result | Where |
| --- | --- | --- | --- |
| 2026-12-16 | Domain: reminder policy (13 ported checks) and strength normalization/traps | 44 passed | Cloud container, Dart 3.14 |
| 2026-12-16 | Domain: schedules (daily, every N hours/days, weekly, as-needed), DST gap/overlap, versions, locked spacing, windows, status derivation, record checks, offline conflicts, double-dose guard | 104 passed in total | Cloud container, Dart 3.14 |
| 2026-12-16 | Local database (Drift/SQLite): one take per dose enforced by storage, append-only journal triggers, archive-not-delete, constraints, undo, idempotent sync merge, two-device conflict kept, outbox, reopen persistence | 18 passed | Cloud container, in-memory and file SQLite |
| 2026-12-16 | App: language switching EN/FR/AR, RTL, 200% text scale, device-language default | 5 passed | Cloud container, Flutter 3.50.3 |

Not yet tested: anything on a phone. Device and manual acceptance checks start with the first installable builds.

## Known Android reminder limits (from the pilot)

Force-stopping the app cancels alarms until it is reopened; swiping from Recents does not. Reboot restoration happens after the first unlock (about 3 minutes observed on an emulator). Revoking exact-alarm access cancels pending exact alarms; reopening reconciles. Do Not Disturb, battery restrictions and manufacturer settings can delay or silence alarms.
