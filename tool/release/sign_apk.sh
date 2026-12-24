#!/usr/bin/env bash
# Signs a finished APK with the permanent release key, so every public APK
# carries the same signature and installs as an update over the previous one.
#
#   tool/release/sign_apk.sh <apk> <pin-file> <signed-apk>
#
# Reads the GitHub secrets from the environment: ANDROID_KEYSTORE_BASE64,
# ANDROID_KEYSTORE_PASSWORD, ANDROID_KEY_ALIAS, ANDROID_KEY_PASSWORD.
# - Nothing but this script, keytool and apksigner runs while the key is
#   there: no Gradle, no Flutter, no package (ADR 0033).
# - The keystore exists only in a private temporary directory for the
#   duration of this script and is deleted afterwards, also on failure.
# - Nothing secret is on a command line, printed, or written elsewhere.
# - Refuses a key that is not the pinned one, and removes an APK whose
#   certificate does not match in the end.
set -euo pipefail

apk=${1:?apk}
pin_file=${2:?pin file}
out=${3:?signed apk}
here=$(cd "$(dirname "$0")" && pwd)
for name in ANDROID_KEYSTORE_BASE64 ANDROID_KEYSTORE_PASSWORD ANDROID_KEY_ALIAS ANDROID_KEY_PASSWORD; do
  if [ -z "${!name:-}" ]; then
    echo "::error::Secret $name is not set. Nothing is signed (docs/release.md)."
    exit 1
  fi
done
[ -s "$pin_file" ] || { echo "::error::$pin_file is missing."; exit 1; }
tools=${BUILD_TOOLS:-$(ls -d "$ANDROID_HOME"/build-tools/*/ | sort -V | tail -1)}

tmp=$(mktemp -d "${RUNNER_TEMP:-${TMPDIR:-/tmp}}/signing.XXXXXX")
chmod 700 "$tmp"
trap 'rm -rf "$tmp"' EXIT
printf '%s' "$ANDROID_KEYSTORE_BASE64" | base64 -d > "$tmp/release.jks" 2>/dev/null \
  || { echo "::error::ANDROID_KEYSTORE_BASE64 is not valid base64."; exit 1; }
unset ANDROID_KEYSTORE_BASE64

# Fail fast: keystore, password and alias must fit, and the key must be the pinned one.
key_sha=$(keytool -list -v -keystore "$tmp/release.jks" -alias "$ANDROID_KEY_ALIAS" \
  -storepass:env ANDROID_KEYSTORE_PASSWORD 2>/dev/null | sed -n 's/^[[:space:]]*SHA256: *//p' | head -1 \
  | tr -d ':' | tr 'A-F' 'a-f') || true
expected=$(tr 'A-F' 'a-f' < "$pin_file" | tr -d ': \r\n')
if [ -z "$key_sha" ]; then
  echo "::error::Cannot open the release key: wrong ANDROID_KEYSTORE_PASSWORD or ANDROID_KEY_ALIAS."
  exit 1
fi
if [ "$key_sha" != "$expected" ]; then
  echo "::error::The key in the secrets ($key_sha) is not the one pinned in $pin_file ($expected)."
  exit 1
fi
echo "Release key matches $pin_file."

# The app needs Android 7, which knows scheme v2; Gradle signed the same way.
"${tools%/}/apksigner" sign --ks "$tmp/release.jks" --ks-key-alias "$ANDROID_KEY_ALIAS" \
  --ks-pass env:ANDROID_KEYSTORE_PASSWORD --key-pass env:ANDROID_KEY_PASSWORD \
  --v1-signing-enabled false --v2-signing-enabled true --v3-signing-enabled false --v4-signing-enabled false \
  --out "$tmp/signed.apk" "$apk"
rm -f "$tmp/release.jks"
unset ANDROID_KEYSTORE_PASSWORD ANDROID_KEY_ALIAS ANDROID_KEY_PASSWORD

# Only the signature may differ, and the libraries stay aligned.
cmp <(unzip -lv "$apk" | awk 'NF >= 8 { print $1, $7, $8 }' | sort) <(unzip -lv "$tmp/signed.apk" | awk 'NF >= 8 { print $1, $7, $8 }' | sort) \
  || { echo "::error::Signing changed the contents of the APK."; exit 1; }
if "${tools%/}/zipalign" -c -P 16 4 "$apk" >/dev/null; then
  "${tools%/}/zipalign" -c -P 16 4 "$tmp/signed.apk" >/dev/null || { echo "::error::Signing lost the alignment."; exit 1; }
fi
APKSIGNER="${tools%/}/apksigner" "$here/verify_apk_cert.sh" "$tmp/signed.apk" "$pin_file"
mv "$tmp/signed.apk" "$out"
