# Dose Companion

A medication reminder and dose record for people who take several medications, and for the family members who help them. Flutter app for iPhone and Android, with a Supabase backend.

**Status: Phase 0 (foundation).** The app currently shows a placeholder screen with language switching. It is not usable for real medications yet.

Dose Companion is a reminder and record-keeping aid. It is not a medical device and gives no medical advice.

## Layout

| Path | What lives there |
| --- | --- |
| `packages/domain` | Pure-Dart rules: schedules, dose status, reminder policy, strength matching. No Flutter imports; tested with `dart test` |
| `lib/data` | Local database, sync, backend API (coming) |
| `lib/platform` | Notifications, alarms, camera, on-device text recognition (coming) |
| `lib/ui` | Screens, theme, languages (English, French, Arabic) |
| `docs/` | `decisions.md`, `testing.md`, `privacy.md`, `benchmarks.md`, `audit.md` |

## Develop

Requires Flutter stable 3.50 or newer.

```sh
flutter pub get
(cd packages/domain && dart pub get && dart test)
flutter test
flutter analyze
flutter run
```

## Rules for this public repo

- Fictional fixtures only. Never commit real medication labels, photos, dose history, personal data, API keys or signing keys.
- `.env` is ignored; copy `.env.example`.
- gitleaks runs on every push.
- Changes go through pull requests that the owner approves.

The Android-only pilot that preceded this rewrite is preserved in `dose-companion-pilot`.
