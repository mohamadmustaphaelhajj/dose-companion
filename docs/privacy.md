# Privacy

Stub; filled in as data flows are built (spec 18). Rules already in force:

- Repo is public: fictional fixtures only; no real labels, photos, dose history, secrets or personal data. gitleaks runs on every push.
- No analytics, advertising, face identification, biometric templates or behavioral profiling.
- No photos or video stored; camera frames are processed in memory only.
- No raw OCR text kept beyond the fields the user confirms.
- Android device and cloud backups of the app's data are disabled.
- Backend region: Supabase Canada Central (`ca-central-1`).
- The app is a reminder and record-keeping aid, not medical advice.
- DIN lookup: when a scanned label shows a DIN, only those 8 digits are sent to Health Canada's public Drug Product Database API (health-products.canada.ca) to show the listed brand and strength as a hint. No name, photo or other label text is sent.
