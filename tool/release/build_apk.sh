#!/usr/bin/env bash
# Builds the release APK without any secret. Its signature is one of a debug
# key made up on the spot; sign_apk.sh replaces it. GATGET_PLATFORMS is only
# for the emulator test in android.yml.
set -euo pipefail

here=$(cd "$(dirname "$0")" && pwd)
apk=build/app/outputs/flutter-apk/app-release.apk
# versionCode = minutes since 2026-01-01 UTC: increases with every build.
code=$(( ($(date -u +%s) - 1767225600) / 60 ))
echo "versionCode $code"
flutter build apk --release --build-number="$code" --target-platform "${GATGET_PLATFORMS:-android-arm,android-arm64}"
"$here/check_apk_libs.sh" "$apk"
{
  echo "version_code=$code"
  echo "sha256=$(sha256sum "$apk" | cut -d' ' -f1)"
} >> "${GITHUB_OUTPUT:-/dev/stdout}"
