# Project decisions

## Intended experience

The first user has an Android phone and a Windows laptop. The Android app provides local offline reminders and camera assistance; a later installable web app provides the Windows companion. People configure their own medication and daily times. Start with a free deployment within service quotas and evaluate costs before expanding distribution.

The camera flow is:

1. Prompt: "Show the medication." Read the bottle's label and compare medication name and strength with the scheduled medication. A label match is evidence about packaging, not bottle contents.
2. Prompt: "Take the medication." Assess a sequence of visible hand and mouth movements. Record only what the detector supports; do not claim confirmed swallowing.
3. Ask the user to confirm they have taken the dose. An automatic detector result alone never writes a taken record.
4. Save the scheduled dose and actual timestamp, plus the confirmation method. Preserve uncertainty and correction events rather than silently overwriting history.

Users are assumed to be acting honestly. Vision accuracy and uncertainty remain engineering concerns even without adversarial users. A failed camera attempt must not ask the user to take medication again; provide manual confirmation and record its method.

## Privacy

- Local-reader paths do not upload camera input. The owner later authorized selected still-photo uploads through OpenAI under standard retention for the personal cloud experiment; see the cloud-reader decision below. Camera inputs are not intentionally persisted by the app or backend.
- Experimental local-model weights and runtime caches are confined to the research branch. Main uses the cloud reader with explicit upload consent; offline-only builds remove network permission.
- Store only the schedule and minimal journal metadata required for history and future synchronization. Do not keep raw OCR text from the rest of a prescription label, which may contain personal information.
- Public GitHub content and demos use fictional medication labels, never a friend's records.
- No analytics, advertising, face identification or biometric templates.
- Future accounts require per-user access rules and a deletion/export design before any personal data is synchronized.

## Reminder behavior

Priority controls escalation, not dose amount or instructions about late/missed doses. The app provides no automatic recommendation to take an additional dose. Uncertainty remains distinct from confirmed, pending and missed states.

Offline support cannot make one disconnected device aware of an entry on another disconnected device. Show synchronization freshness and handle conflicting events when reconnecting. Do not present stale data as current certainty.

## Initial implementation choices

- Native Android application using Java 17 and framework views; minSdk 26.
- A pure Java core module, with scheduling and explicit confirmation rules independent of the interface.
- SQLite storage with transactions, foreign keys, and a unique constraint for a taken dose's scheduled identity.
- Daily times use the schedule's saved time zone; they do not automatically change while traveling.
- Archive rather than hard-delete medications so journal entries retain their context.
- No fake CV results, simulated reminders, example patient records, or placeholder authentication in production flows.
- Java avoids adding a separate language/plugin toolchain to the first milestone; CV, reminders and sync are separate subsequent changes. Revisit UI architecture when the workflows mature.

## Delivery and review

The current experimental OCR/local-VLM design, pinned model, phone benchmarks and reproduction steps are preserved on the experimentation branch. Setup scans yield editable suggestions requiring user confirmation; daily matching compares independent readings with the confirmed profile. Routine OCR searches for confirmed profile details and compares observed strength exactly. The optional VLM receives neither expected values nor the OCR answer. This does not train the model on the user's bottle.

This workspace initially had Java but no Android SDK or Android Studio. After Android Studio and the SDK were installed, the debug APK built successfully using Gradle 8.13 and JDK 22. It was installed and launched on the user's ARM64 API 37 emulator on November 19, 2026, and the initial screen was visually checked. Full workflow and physical-device testing are still required before claiming the Android app works end to end.

Each milestone should produce a reviewable change. Ask the owner before every commit. The connected GitHub tools support changes in existing repositories but currently expose no repository-creation operation; the owner may need to create the empty public repository first.

## Reminder milestone

Reminders use a separate SQLite queue (database version 2), a single local AlarmManager alarm, and explicit notification/alarm permissions. The migration preserves the version 1 journal. Notification actions open a specific scheduled dose, snooze ten minutes, or record uncertainty. Dismissal and uncertainty pause that occurrence without marking it taken. Repeat counts are bounded by priority and stop before the next dose or after two hours.

Keep the validated reminders tree staged before starting camera edits. A tree/patch checkpoint in `.git` allows a later reminder-only commit while preserving uncommitted camera work. No commit is made by checkpointing, and the owner must approve the actual commit. See `docs/reminder-testing.md`.

## Sequential prescription review

The current scanner asks for name, strength and directions separately, with explicit review and confirmation before every transition. It uses OCR without loading the experimental VLM. Directions can be collected in sections and corrected by the user; quantities and reminder times are never inferred. Database v3 adds only a table of user-confirmed directions, preserving the v1/v2 medication, reminder and journal records. Confirmed fields survive rotation while unconfirmed OCR and image buffers are discarded.

## Local extraction feature branch

The owner authorized implementing and committing a local-model experiment on `feature/local-label-extraction`. The branch retains the existing scanner and adds a separate two/three-photo, per-image LFM2.5-VL-1.6B-Extract flow. Model drafts and independent OCR are shown with source photos; differing strengths or directions require explicit human review. Expected prescription values are withheld from the model. Photos and unconfirmed readings are discarded on background/rotation. No cloud inference, automatic dose logging or automatic prescription scheduling is introduced. Build with `-PlocalExperiment=true` for an isolated app and journal. Reproduction and measurements are preserved on `feature/label-reader-experiments`.

## Single combined label image

Following owner testing, the branch now assembles overlapping photos **before** extraction. OpenCV 4.12.0 ORB/RANSAC registers adjacent photos with bounded scale/rotation, rejects weak/missing overlaps, and selects one side of each overlap rather than blending duplicate text. The user reviews the actual joined pixels and seams before exactly one model call. OCR is an independent reading of that same joined image. Expected prescription values remain withheld. This is not full cylindrical unwarping; real bottle curvature can require retaking photos. Panorama and source images are cleared on background/rotation. Current validation and measured model errors are recorded in the experiment guide.

## Cloud photo-reader personal experiment

The owner rejected constrained bottle rotation and requested a few separate photos sent together to a cloud model. They selected OpenAI, requested help with API setup, and explicitly allowed standard API retention for their personal experiment after being told about up-to-30-day abuse-monitoring retention and approval requirements for Zero Data Retention. The Lab cloud build uses one multi-image Responses API request, `store:false`, a server-held API key, and separate upload and result confirmations. The Mac localhost/USB bridge has no image/request-body logging or persistence. This personal approval does not establish medical-data compliance or cover a public rollout. Ordinary offline builds retain no internet permission. Current setup and checks are in [the cloud guide](cloud-label-reader.md).

## Main/API version and experiment archive

The owner authorized publishing the cloud API version to main and preserving experimental work on a feature branch. The complete prior snapshot is on `feature/label-reader-experiments`; main retains the journal, reminders, sequential OCR scanner and cloud multi-photo reader, without local VLM/panorama runtime dependencies. Cloud reading is enabled by default; `-PcloudExperiment=false` keeps an offline-only build, and `-PcloudExperiment=true` retains the isolated Lab install for development.

---

# Flutter rewrite decisions (from 2026-12-16)

The sections above are the pilot's decisions, carried forward for context. Entries below govern the Flutter rewrite and win where they differ. Full spec: `dose-companion-specs.md` (owner's project files). Build plan and the "Decisions so far" table are in the owner's plan document.

| Date | Decision | Why |
| --- | --- | --- |
| 2026-12-16 | Rewrite in Flutter (iOS 15+, Android 8.0+/API 26) in this repo; `dose-companion-pilot` stays untouched as the reference | Spec D1; owner choice |
| 2026-12-16 | Work on branches; the owner approves each pull request before it merges to `main` (replaces "ask before every commit") | Owner choice |
| 2026-12-16 | Layers: `packages/domain` (pure Dart, no Flutter imports), `lib/data`, `lib/platform`, `lib/ui` | Spec 15.1; domain tests run with `dart test` and no device |
| 2026-12-16 | State management: Riverpod 3 | Mainstream, compile-safe providers, testable without widgets, overrides make fakes easy for alarms/camera/backend |
| 2026-12-16 | Pilot rule "a detector alone never writes a taken record" is relaxed: the detector may write an `observed` record only when the full sequence passes thresholds, only when auto-log is enabled for that patient, and always with a visible Undo; failed detection never writes anything | Spec 11.5 |
| 2026-12-16 | iPhone ring: AlarmKit alarm (iOS 26+) is the main offline ring, Open goes to the camera check; CallKit dropped or demoted | Owner; a local alarm cannot raise CallKit from a killed app |
| 2026-12-16 | Two devices recording the same slot offline: server keeps both, earliest time wins, "Recorded on two devices" + caregiver alert; each phone still refuses a second taken locally | Owner; reconciles spec 5.3 and 6.4 |
| 2026-12-16 | iOS 64-notification limit: group same-time doses, fill nearest-first to 60, top up on open/background refresh/push, caregiver sees "scheduled through [day]" | Owner |
| 2026-12-16 | Label scanning languages: English and Turkish; no Arabic label OCR. App UI languages: EN, FR, AR | Owner |
| 2026-12-16 | DIN lookup (Health Canada) kept as an optional setup-time hint | Owner |
| 2026-12-16 | Schedule pattern `every_n_days`; patient meal-time and bedtime profile; `Person.auth_user_id` | Owner; spec gaps |
| 2026-12-16 | Already-taken warning when the slot is taken or the last dose was less than half the normal gap ago; warning, never a block | Owner |
| 2026-12-16 | One circle per parent | Owner |
| 2026-12-16 | Escalation: first delivery rings, follow-ups are notifications (to be reviewed in use) | Owner |
| 2026-12-16 | C1: daylight-saving fall-back hour yields one dose, not two | Owner; avoids a double reminder |
| 2026-12-16 | C2: a strength found only inside the directions is used only when it exactly matches the saved strength and no other strength is visible | Owner |
| 2026-12-16 | C3: name fuzziness at most 1 character for names of 6+ letters; aliases explicit and user-confirmed; strength always exact | Owner |
| 2026-12-16 | C4: keep the pilot's per-field multi-frame evidence model; hit count configurable 2–3, default set from device measurements | Owner |
| 2026-12-16 | Strength amounts are compared as normalized decimal strings, never floating point; a leading-dot amount (".5 mg") is rejected as unknown | A lost leading digit must never become a value |
| 2026-12-16 | Locked daily patterns allow anchors no closer than half the even spacing (twice daily: 6 h, three times: 4 h, four times: 3 h); every-N-hours requires N to divide 24 | Spec 6.8 asks for a minimum spacing but gives no number; adjustable later |
| 2026-12-16 | Slot key `item|v<version>|<date>|<time>|<repeat>`; schedule versions cover slots from their effective instant to the next version's | Spec 5.1 |
| 2026-12-16 | Time zones via the pure-Dart `timezone` package (IANA database bundled) | Keeps the domain package Flutter-free |
| 2026-12-16 | Local DB: Drift on SQLite via `drift_flutter`. Journal is append-only (UPDATE/DELETE triggers abort); items cannot be deleted. One effective take per slot is enforced by an `active_takes` table keyed by slot; local takes are refused there, remote takes from another device are journaled alongside | Spec 5.3, 6.4, decision 4 |
| 2026-12-16 | Database encryption (SQLCipher vs OS file protection) deferred until Phase 0 benchmarks on the parents' phones | Spec 18.2 asks to document the choice; measured cost first |
| 2026-12-16 | Backend: Supabase project `dose-companion` in ca-central-1 (Canada), free tier. Schema in `supabase/migrations/`, applied through the Supabase connector | Spec 4, 18 |
| 2026-12-16 | Invite codes: 8 characters without look-alikes (no 0/1/O/I/L), 24 h expiry, single use, only a SHA-256 hash stored; redeem throttled at 5 failures per user per 15 min; errors returned as values so failed attempts are counted | Spec 4.3, 15.2 |
| 2026-12-16 | All writes that cross roles (create circle, invite, redeem, remove caregiver) go through SECURITY DEFINER functions that check the caller; tables have RLS with no delete policies; `invites` and `invite_failures` have no policies and are reachable only through those functions. Helper functions `is_member`/`my_role`/`my_person_id` answer only about the caller, so exposing them via RPC leaks nothing (advisor warnings accepted) | Spec 15.2 |
| 2026-12-16 | Server journal is append-only by trigger, also for the service role; two takes for one dose are both stored (decision 4) | Spec 5.3 |
| 2026-12-17 | Reminder buttons are "Snooze 10 min" and "I'm not sure" only; no "Taken" button, so every take passes the early and recent-dose questions. Snoozes live in `local_settings` (phone only, not the journal) | Spec 7.2 |
| 2026-12-17 | Battery: the app asks Android directly to let it run in the background (`REQUEST_IGNORE_BATTERY_OPTIMIZATIONS`), falling back to the system list. Allowed for sideloaded builds; before any Play Store release, re-check Play's policy for this permission (medication reminders are the app's core function) | Spec 7.3 |
| 2026-12-17 | Sync (patient phone): signs in silently with a Supabase anonymous account; on first sync claims its offline-created circle and patient ids with `claim_my_circle`, so every uploaded row keeps its local id. Items are upserted, schedules and events inserted with "on conflict do nothing", so retries are harmless. Events from other devices are pulled by server `received_at` | Spec 4.1, 5.3 |
| 2026-12-17 | The Supabase URL and publishable key are committed in `lib/config.dart`. They are public by design (shipped inside every app copy); row-level security is the protection and is tested live. No secret or service-role key is ever in the app or repo | Spec 15 |
| 2026-12-17 | Family members join with the patient's code only (anonymous account on their phone) until the owner chooses an email or Google/Apple sign-in. If they change phones, the patient makes a new code. Their view reads from the server and says when the patient's phone last reported | Spec 4.1, 4.2, 13; owner decided 2026-12-17: code only for now, email later |
| 2026-12-17 | The patient can change a medication's daily times or stop it from "My medications". New times apply at once, unless a dose of that medication was already recorded today; then they start tomorrow at midnight, so today's recorded dose never shows up a second time under a new time. Name and strength are not editable here (stop and re-add instead) | Spec 4.3, 6.6 |
| 2026-12-17 | First launch asks, in the chosen language: language, "Who uses this phone?" (I take medicines / I help a family member), then for the patient one permission at a time (notifications, alarms, battery), each with a plain reason and "Not now". Steps already allowed are skipped. Today no longer asks on every start; anything skipped shows on Today's setup card. A family member's phone opens on the people they help and is never asked for reminder permissions. Phones set up before this (a patient already saved) skip it | Spec 7.3, 16, 19 |
| 2026-12-17 | A family member's History shows the last 7 days before today from the server (one snapshot read). Unrecorded doses read "Missed" for family and "Not recorded" for the patient | Spec 6.9, 13 |
| 2026-12-17 | Late doses are shown in the family member's app (banner and count) using the default 30-minute threshold, computed on their phone from the server snapshot. Push alerts and server-side overdue checks wait for the Firebase push key; the threshold becomes a setting then | Spec 13 |
| 2026-12-17 | Adding a medication offers "Which days" (every day, some weekdays, every N days from 2 to 30) and "How important is it not to miss?" (normal, important, very important, which only changes reminder cadence). Every-N-days starts today if one of its times is still ahead, otherwise tomorrow. Changing times keeps the days | Spec 6.2, 7.2 |
| 2026-12-17 | As-needed (PRN) medications have no reminders. Each take gets its own slot key (`<item>|prn|<event id>`), so one-take-per-slot never blocks a second dose the same day. A minimum gap and daily maximum are stored only if the person ticks that the label prints them; reaching either shows a calm warning with "Record anyway", never a block, and the app never suggests taking one. Past as-needed takes appear in History at the time taken | Spec 6.2, 12 |
| 2026-12-17 | Label reading starts with a pure-Dart parser (`LabelParser`) for English, Turkish and French text: one strength or none (two different strengths are never chosen between), DIN/NIP, the original directions text unchanged, and timing only from a closed vocabulary (times a day, every N hours, as needed). Unclear or contradictory text stays unknown for the person to choose. The camera and ML Kit step comes next | Spec 9.1, 9.5 |
| 2026-12-17 | "Scan the label" on the add screen takes one photo with the camera, reads it on the phone with ML Kit (Latin script: English, Turkish, French), deletes the photo right away, and fills the form from `LabelParser`. The directions are shown verbatim and saved with the DIN; "N times a day" starts at 8:00 (8/20, 8/14/20, 8/12/16/20) and "every N hours" from 8:00, both editable; unclear timing says "Choose the times yourself". Not yet: live camera guidance, multiple views, the label-locked schedule and the DIN database check (spec 9.1) | Spec 9.1, 9.5 |
| 2026-12-17 | Label-locked schedule (spec 6.8): when a scanned label says how often (N times a day or every N hours), the schedule is saved locked. Times can move; doses can't be added or removed, and N-times-a-day times must keep half the even gap (twice a day: 6 h). Every-N-hours is saved as that pattern, so moving one time moves them all. Before saving, "Not what the label says? Choose myself" drops the lock so a misread never traps the person; after saving, changing how often means stopping the medication and scanning the new label. The repository refuses locked changes that break the rule | Spec 6.8, 9.1 |
| 2026-12-17 | Dose-time bottle check rules (`LabelMatcher`, pure Dart): a prescription matches only when its name or an alias (fuzzy: accents, case, one or two OCR slips, split words) and its exact strength appear anywhere on the label. Same name with only other strengths gives "different prescription", never a match or a silent update. Vitamins match by tapped words: every number exactly, at least half of the other words. A verdict counts only after it repeats on 2 (or 3) frames in a row | Spec 8.1, 9.3 |
| 2026-12-17 | Bottle check at dose time, first version (spec 10.3 step 1, 8.1): a prescription dose with a readable strength shows "Check the bottle". One photo is read on the phone and matched by name and exact strength. Right bottle offers "I took it" (the usual early/recent questions still apply); another strength says it may be a new prescription and records nothing; another of the person's medications is named ("This is X, not Y"); unclear offers to try again. The take is still `self_reported` (no pill-taking detection yet) and its `verification` notes `{"bottle": "label_exact"}`. The live camera with the 2-frame rule replaces the single photo later | Spec 5.4, 8.1, 10.3 |
| 2026-12-17 | Vitamins and supplements (spec 9.2, 9.3): the add screen asks "Prescription" or "Vitamin or supplement". For a vitamin, "Photograph the bottle" shows the words read from the photo as chips (amounts such as "1000 IU" stay whole); the person taps at least one, and tapping fills an empty name. Only the tapped words are saved (`verification_method = tapped_words`, `verification_params.tokens`); the photo and other text are dropped. Vitamin schedules are never label-locked. "Check the bottle" then matches by those words (numbers exact), and any bottle check names a vitamin shown by mistake. Word chips stand in for boxes drawn on the photo for now | Spec 6.8, 9.2, 9.3 |
| 2026-12-17 | DIN lookup as a hint (spec 9.1 step 3, owner kept it 2026-12-16): when a scanned prescription label shows a DIN, the phone asks Health Canada's Drug Product Database (`drugproduct?din=` then `activeingredient?id=`, 5-second limit). It shows "Health Canada lists this DIN as …", fills the name or strength only if empty, and flags a strength that disagrees until it is corrected. Brand and ingredient names are saved as aliases so the bottle check accepts either. Offline, unknown or slow gives no message and never blocks saving. Only the 8 digits are sent | Spec 8.1, 9.1, 9.4 |
| 2026-12-17 | Reminders get a "Show the bottle" button (spec 10.2 tier 2), first on Android and iOS. It opens the app (also from closed, via the launch details) straight into the bottle check for the first open dose in that reminder that can be checked; a dose already taken, or one with nothing to match, just shows Today. The button records nothing; "I took it" in the result does, with the usual questions | Spec 10.1, 10.2 |
| 2026-12-17 | Wrapped labels (spec 9.1 step 1, up to 4 views): after a scan, "Read another side" takes another photo and reads all sides together. Fields the person changed are kept; empty or untouched ones are refilled; the label-locked schedule is reapplied only if the timing read changes. For vitamins, new words are added and earlier taps kept. Side texts stay in memory only while adding | Spec 9.1 |
| 2026-12-17 | Live bottle check (spec 10.3 step 1, 8.1): "Check the bottle" (and "Show the bottle" on a reminder) opens the back camera with no shutter. Every frame is read on the phone; a result counts only when two frames in a row agree, and "nothing found" never decides. Right bottle, another strength or another medication then shows the same answers as before. After 8 seconds without a result it says so and offers "Keep trying"; "Take a photo instead" and "Camera not working? Log it myself" are always there. If the camera can't start it falls back to the photo; if camera access was refused it explains how to allow it. One button switches cameras. The camera stops on leaving the screen or the app; frames are never saved. The microphone permission the camera plugin adds is removed. | Spec 8.1, 10.3, 15, 17 |
| 2026-12-17 | The bottle check remembers on each phone whether the front or back camera was last used (spec 11), kept on the phone only and never synced; it starts on the back camera | Spec 11 |
| 2026-12-17 | Phone check (spec 17 benchmark harness): a developer screen opened by pressing and holding the "Today" title, so parents won't open it by accident. It shows start time, camera start, camera frames per second, label reads per second, live bottle-check times and save time against the spec targets, with "Copy results" for pasting into docs/benchmarks.md. English only because it is a testing tool; nothing is saved or sent | Spec 17 |
| 2026-12-17 | Bottle check on/off per medication (spec 8, Phase 3): a switch "Check the bottle with the camera" under each medication in My medications and on a family member's view, shown only when there is something to match. `verification_method = 'none'` now means off; prescriptions with a strength store `label_exact` (phone database v2 and the server migration convert older rows). Tapped words stay saved while off. `items.verification_updated_at` records the change; the later change wins between the parent's phone and the family's (compared in whole seconds, as the phone stores them). With the check off, "Check the bottle" is hidden and "Taken" works as before; the medication is still recognised if its bottle is shown by mistake for another dose | Spec 8, 10.3 |
| 2026-12-17 | First phone test: scanning filled nothing and the bottle check never matched. Not yet known whether the reader fails or reads text the parser misses. Added: a message with the reason when a photo can't be read (the technical part stays English), reader counts on the Phone check (frames it couldn't take, errors with the last one, letters in the last text read, never the text itself), and R8 keep rules for ML Kit in release builds as a precaution | Spec 9.1, 17 |
| 2026-12-17 | Live setup scan (spec 9.1 step 1, after the first phone test read "Oniten" from a tilted photo): "Scan the label" opens the back camera and reads every frame. A prescription fills in once the same name and strength come on two frames in a row; a vitamin once the same words (two or more) do. "Use what you see now" takes the latest readable view without waiting, "Take a photo instead" keeps the old single photo, and after 8 seconds it says how to hold the label. Frames are never saved; the camera stops on leaving or backgrounding. Falls back to the photo if the camera can't start | Spec 9.1, 17 |
| 2026-12-17 | "Mark it on a photo": boxes on each line ML Kit read; the person taps a line and says Name or Strength (prescriptions) or taps lines whose words identify the bottle (vitamins). The whole photo is parsed first, then marked fields win. A marked name the person then corrects is saved as an alias, so the bottle check still matches the phone's reading. The marked region is not re-read enlarged yet. | Owner asked for a way to point the reader at the right text; tapping read lines needs no drawing and works one-handed. |
