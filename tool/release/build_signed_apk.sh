#!/usr/bin/env bash
# Builds the release APK signed with the permanent release key. Used by
# release.yml only, so every public APK carries the same
# signature and installs as an update over the previous one.
#
#   tool/release/build_signed_apk.sh <pin-file>     # android/release-cert.sha256
#
# Reads the GitHub secrets from the environment: ANDROID_KEYSTORE_BASE64,
# ANDROID_KEYSTORE_PASSWORD, ANDROID_KEY_ALIAS, ANDROID_KEY_PASSWORD.
# GATGET_PLATFORMS is only for the emulator test in android.yml.
# - The keystore exists only in a private temporary directory for the
#   duration of this script and is deleted afterwards, also on failure.
# - Passwords go to Gradle through the environment of this process only;
#   nothing secret is written to the repository, printed or uploaded.
# - Fails before building if the key does not match the pin, and after
#   building if the APK's certificate does not match it.
set -euo pipefail

pin_file=${1:?pin file}
here=$(cd "$(dirname "$0")" && pwd)
for name in ANDROID_KEYSTORE_BASE64 ANDROID_KEYSTORE_PASSWORD ANDROID_KEY_ALIAS ANDROID_KEY_PASSWORD; do
  if [ -z "${!name:-}" ]; then
    echo "::error::Secret $name is not set. Nothing is built (docs/release.md)."
    exit 1
  fi
done
[ -s "$pin_file" ] || { echo "::error::$pin_file is missing."; exit 1; }

tmp=$(mktemp -d "${RUNNER_TEMP:-${TMPDIR:-/tmp}}/signing.XXXXXX")
chmod 700 "$tmp"
trap 'rm -rf "$tmp"' EXIT
printf '%s' "$ANDROID_KEYSTORE_BASE64" | base64 -d > "$tmp/release.jks" 2>/dev/null \
  || { echo "::error::ANDROID_KEYSTORE_BASE64 is not valid base64."; exit 1; }
unset ANDROID_KEYSTORE_BASE64

export GATGET_KEYSTORE_FILE="$tmp/release.jks"
export GATGET_KEYSTORE_PASSWORD="$ANDROID_KEYSTORE_PASSWORD"
export GATGET_KEY_ALIAS="$ANDROID_KEY_ALIAS"
export GATGET_KEY_PASSWORD="$ANDROID_KEY_PASSWORD"
export GATGET_REQUIRE_RELEASE_KEY=true
unset ANDROID_KEYSTORE_PASSWORD ANDROID_KEY_ALIAS ANDROID_KEY_PASSWORD

# Fail fast: keystore, password and alias must fit, and the key must be the pinned one.
key_sha=$(keytool -list -v -keystore "$GATGET_KEYSTORE_FILE" -alias "$GATGET_KEY_ALIAS" \
  -storepass:env GATGET_KEYSTORE_PASSWORD 2>/dev/null | sed -n 's/^[[:space:]]*SHA256: *//p' | head -1 \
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

# versionCode = minutes since 2026-01-01 UTC: increases with every build.
code=$(( ($(date -u +%s) - 1767225600) / 60 ))
echo "versionCode $code"
if [ -n "${GITHUB_ENV:-}" ]; then echo "VERSION_CODE=$code" >> "$GITHUB_ENV"; fi
flutter build apk --release --build-number="$code" --target-platform "${GATGET_PLATFORMS:-android-arm,android-arm64}"

"$here/check_apk_libs.sh" build/app/outputs/flutter-apk/app-release.apk
"$here/verify_apk_cert.sh" build/app/outputs/flutter-apk/app-release.apk "$pin_file"
