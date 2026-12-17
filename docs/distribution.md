# Test builds without a cable (Android)

Every night at 3 AM Toronto time, if `main` changed in the last 24 hours, CI
builds a signed release APK and sends it through Firebase App Distribution to
the tester group `family` (at most one email a day). Testers get an email
and install or update with the Firebase App Tester app. A build can also be
sent by hand: Actions > "Distribute Android test build" > Run workflow.

## One-time setup (owner)

1. **Firebase Android app.** Package `com.dosecompanion.dose_companion`. Its App
   ID is public and lives in `.github/workflows/distribute-android.yml`.
2. **Service account.** Google Cloud console > IAM & Admin > Service accounts >
   Create, role *Firebase App Distribution Admin*, Keys > Add key > JSON. Paste
   the whole file into the GitHub secret `FIREBASE_SERVICE_ACCOUNT`, then
   delete the file.
3. **Signing key.** On your Mac, in the repo folder: `bash tool/make_signing_key.sh`.
   It makes the key with openssl, copies each value to the clipboard in turn,
   and tells you which secret to paste it into (`ANDROID_KEYSTORE_BASE64`,
   `ANDROID_KEYSTORE_PASSWORD`). Store the folder it creates in a password
   manager. If the key is lost, phones must uninstall the app (losing local
   data) before installing new builds.
4. **Testers.** Firebase console > App Distribution > Testers & Groups > add a
   group with alias `family` and add each tester's email. Tester emails stay in
   Firebase, never in this repo.

No secret is stored in the repo. CI checks the signing path on every push with
a throwaway key made on the runner.

## Not covered yet

iOS test builds (TestFlight) need an Apple Developer account.
