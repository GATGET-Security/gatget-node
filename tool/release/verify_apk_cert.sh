#!/usr/bin/env bash
# Checks that an APK is signed with exactly the pinned certificate.
#
#   tool/release/verify_apk_cert.sh <apk> <pin-file> [--allow-debug]
#
# <pin-file> holds the certificate SHA-256 (hex, colons optional). Without
# --allow-debug a debug certificate ("CN=Android Debug") is refused. Prints
# only public data (certificate DN and SHA-256), also to the job summary.
set -euo pipefail

apk=${1:?apk}
pin_file=${2:?pin file}
allow_debug=${3:-}
apksigner=${APKSIGNER:-$(ls -d "$ANDROID_HOME"/build-tools/*/ | sort -V | tail -1)apksigner}

certs=$(mktemp)
trap 'rm -f "$certs"' EXIT
"$apksigner" verify --print-certs "$apk" > "$certs" || { echo "::error::apksigner could not verify $apk."; exit 1; }
grep -E 'certificate (DN|SHA-256 digest)' "$certs" || true

actual=$(grep 'certificate SHA-256 digest' "$certs" | sed 's/.*: *//' | tr 'A-F' 'a-f' | tr -d ': ' | sort -u)
expected=$(tr 'A-F' 'a-f' < "$pin_file" | tr -d ': \r\n')
if [ -n "${GITHUB_STEP_SUMMARY:-}" ]; then
  {
    echo "### APK signing certificate"
    echo '```'
    grep -E 'certificate (DN|SHA-256 digest)' "$certs" || true
    echo '```'
    echo "Pinned in \`$pin_file\`: \`$expected\`"
  } >> "$GITHUB_STEP_SUMMARY"
fi
if [ "$allow_debug" != "--allow-debug" ] && grep -q 'CN=Android Debug' "$certs"; then
  echo "::error::The APK is signed with a debug key."
  exit 1
fi
if [ -z "$actual" ] || [ "$actual" != "$expected" ]; then
  echo "::error::APK certificate ($actual) does not match $pin_file ($expected). Installed apps could not be updated with it."
  exit 1
fi
echo "Signing certificate matches $pin_file."
