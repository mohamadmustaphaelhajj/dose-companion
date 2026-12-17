# Testing

## Run locally

```sh
cd packages/domain && dart test      # domain rules, no Flutter
flutter test                         # app widget tests (EN/FR/AR, RTL, 200% text)
flutter analyze && dart format --set-exit-if-changed lib test packages
```

Backend security tests: run `supabase/tests/rls_and_invites_test.sql` as one script against a Supabase project (SQL editor or `psql`). It creates fictional users, runs every check, and ends by raising `ALL BACKEND TESTS PASSED (rolled back)`, so nothing is kept. Any failure raises `FAILED: <check>`. `supabase/tests/sync_test.sql` works the same way and ends with `ALL SYNC TESTS PASSED (rolled back)`.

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
| 2026-12-17 | Sync engine with an in-memory backend: claim once, upload items/schedules/events, idempotent re-run, offline then catch-up with nothing lost, undo after its take, another device's take merged and shown, unknown-item events wait, device health report, overlapping syncs | 64 app tests passed in total | Cloud container, Flutter 3.50.3 |
| 2026-12-17 | Backend sync (`supabase/tests/sync_test.sql`): claim own ids (idempotent), upload with client ids and repeat safely, device-health upsert; another account cannot claim, read or write the circle; signed-out callers cannot claim | All passed, rolled back | Live project, ca-central-1 |
| 2026-12-17 | Family screen: opening it sets up the patient and registers the circle; add a family member shows a single-use code ("ABCD 2340" style, left-to-right in Arabic); caregivers listed, removed ones and the patient hidden; remove asks first; offline shows a clear message, retry works | 68 app tests passed in total | Cloud container, Flutter 3.50.3 |
| 2026-12-17 | Backend: claimed patient creates a caregiver code, family member redeems it and sees doses, patient sees and removes them, removed member sees nothing | Passed, rolled back | Live project, ca-central-1 |
| 2026-12-17 | Family member's side: first invite asks the patient's name (family never sees "Me") and syncs it; join with a code (spaces, dashes, lowercase accepted); wrong, expired and short codes explained; the helped person's day from the server with statuses and "last update from their phone", or a plain "may be offline" | 71 app tests passed in total | Cloud container, Flutter 3.50.3 |
| 2026-12-17 | Chosen language remembered after restart (also used by reminder buttons in the background); family member sees the patient's phone checklist (notifications, alarms, battery) from its last report | 72 app tests passed in total | Cloud container, Flutter 3.50.3 |
| 2026-12-17 | Family member records a dose for the person they help: asks first, cancel records nothing, the record is `caregiver_recorded` by them for the right patient and dose; taken and skipped doses offer no button | 73 app tests passed in total | Cloud container, Flutter 3.50.3 |
| 2026-12-17 | Family member adds a medication for the parent (in the parent's time zone) and stops one, after asking; the parent's phone pulls new medications, schedules and stops on its next sync, does not push them back, and re-plans reminders | 75 app tests passed in total | Cloud container, Flutter 3.50.3 |
| 2026-12-17 | Backend: a family member can add a medication and schedule for the parent and archive it; the parent's account sees both | Passed, rolled back | Live project, ca-central-1 |
| 2026-12-17 | My medications: list by name with times; change times before any dose today applies now; after a dose today the new times start tomorrow and today's dose shows once; stop asks first, empties Today and cancels its reminders; name and strength locked while changing times | 79 app tests passed in total | Cloud container, Flutter 3.50.3 |
| 2026-12-17 | First launch: language switch applies at once and is kept; patient path asks notifications, alarms and battery one at a time, skips what is already allowed, "Not now" leaves it to the setup card; restart opens Today; family member path joins with a code and opens on the people they help, never asked for permissions, and can switch to reminders; older installs open on Today | 83 app tests passed in total | Cloud container, Flutter 3.50.3 |
| 2026-12-17 | Family member's History of the person they help: the 7 days before today, newest first, taken time shown, unrecorded doses say "Missed", today left out; offline says so and retry works | 85 app tests passed in total | Cloud container, Flutter 3.50.3 |
| 2026-12-17 | Family member's view: "N of M taken so far today"; a dose not recorded 30 minutes after its time shows a late banner; if the parent's phone has not reported since then, the banner says it may be offline instead of implying a miss; nothing late before 30 minutes or once taken; home list says "Nothing late" or the count | 89 app tests passed in total | Cloud container, Flutter 3.50.3 |
| 2026-12-17 | Which days and importance: weekday medications appear only on their days; every-N-days counts from today if a time is still ahead, else tomorrow; priority saved and used for reminder cadence; changing times keeps the days; family member's added medication reaches the server with its days, anchor and priority; "Choose at least one day"; My medications lists "Mon, Wed"; Save stays pinned at the bottom | 93 app tests passed in total | Cloud container, Flutter 3.50.3 |
| 2026-12-17 | As-needed medications: no slots or reminders; "I took one now" allows several a day; label gap and daily maximum warn but never block, and only when entered from the label; undo reverses the latest; last take still shown the next day; family member sees today's takes; Today says "Nothing scheduled for today" instead of "No medications yet" when medications exist | 97 app tests passed in total | Cloud container, Flutter 3.50.3 |
| 2026-12-17 | History lists past as-needed takes at the local time taken (today's stay on Today); `Zones.timeOf` gives the local clock time, including summer time | 98 app tests, 118 domain tests passed | Cloud container, Flutter 3.50.3 |
| 2026-12-17 | Label parser on fictional EN/TR/FR labels: name before strength, one strength only (25 mg vs 2.5 mg, mcg vs mg, UI→IU), DIN/NIP, directions kept verbatim, timing in three languages, as-needed wins over a gap, contradictions stay unknown, quantity only when clear | 13 new domain tests | Cloud container, Dart (Flutter 3.50.3) |
| 2026-12-17 | Scan the label (with a fake reader): name, strength and twice-daily times filled, directions shown verbatim and saved with the DIN; unclear directions leave times alone; an as-needed label switches to Only when needed; unreadable says so; cancel changes nothing. ML Kit and the camera themselves are not tested here | 101 app tests passed in total | Cloud container, Flutter 3.50.3 |

Not yet tested: the app talking to the live backend (needs anonymous sign-in turned on, and a phone), anything on a phone (including the camera and ML Kit label reading), including reminder buttons tapped while the app is closed (they run in a background isolate). Device and manual acceptance checks start with the first installable builds.

## Known Android reminder limits (from the pilot)

Force-stopping the app cancels alarms until it is reopened; swiping from Recents does not. Reboot restoration happens after the first unlock (about 3 minutes observed on an emulator). Revoking exact-alarm access cancels pending exact alarms; reopening reconciles. Do Not Disturb, battery restrictions and manufacturer settings can delay or silence alarms.
