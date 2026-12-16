#!/usr/bin/env bash
# Creates the Android signing key for Dose Companion test builds, on your own
# computer, and helps you paste it into GitHub secrets. Nothing is uploaded by
# this script. Uses only openssl (built into macOS); no Java needed.
#
# Usage:  bash tool/make_signing_key.sh
#
# Keep the folder it creates (and the password) somewhere safe, such as a
# password manager. If the key is lost, phones must uninstall the app (losing
# local data) before they can install new builds.
set -euo pipefail

out="${DC_SIGNING_DIR:-$HOME/DoseCompanionSigning}"
if [ -e "$out/release.p12" ]; then
  echo "A key already exists at $out/release.p12. Not overwriting it." >&2
  exit 1
fi
mkdir -p "$out"
chmod 700 "$out"
cd "$out"

password="$(openssl rand -hex 24)"
openssl req -x509 -newkey rsa:4096 -sha256 -days 10950 -nodes \
  -keyout key.pem -out cert.pem -subj "/CN=Dose Companion/O=Dose Companion" 2>/dev/null
openssl pkcs12 -export -inkey key.pem -in cert.pem -name upload \
  -keypbe AES-256-CBC -certpbe AES-256-CBC \
  -out release.p12 -passout "pass:$password"
rm -f key.pem cert.pem
printf '%s\n' "$password" > password.txt
base64 < release.p12 | tr -d '\n' > release.p12.base64.txt
chmod 600 release.p12 password.txt release.p12.base64.txt

echo
echo "Signing key created in $out"
if [ "${DC_NONINTERACTIVE:-}" = 1 ] || ! command -v pbcopy >/dev/null; then
  echo "Secret ANDROID_KEYSTORE_BASE64 = contents of $out/release.p12.base64.txt"
  echo "Secret ANDROID_KEYSTORE_PASSWORD = contents of $out/password.txt"
  exit 0
fi

echo
echo "Open GitHub: repo Settings > Secrets and variables > Actions > New repository secret."
pbcopy < release.p12.base64.txt
read -r -p "1/2 Copied. Name the secret ANDROID_KEYSTORE_BASE64, paste, Add secret. Then press Enter here. "
pbcopy < password.txt
read -r -p "2/2 Copied. Name the secret ANDROID_KEYSTORE_PASSWORD, paste, Add secret. Then press Enter here. "
printf '' | pbcopy
echo
echo "Done. Now save the folder $out (or at least release.p12 and password.txt)"
echo "in your password manager, then you may delete the folder from this Mac."
