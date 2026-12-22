#!/usr/bin/env bash
# Of the WireGuard library only its Go part may be in the APK; the programs
# for rooted phones are GPL (ADR 0024).
#
#   tool/release/check_apk_libs.sh <apk>
set -euo pipefail

libs=$(unzip -Z1 "${1:?apk}" 'lib/*' | xargs -n1 basename | sort | uniq -c)
echo "$libs"
if ! grep -q libwg-go.so <<< "$libs" || grep -qE 'libwg(-quick)?\.so' <<< "$libs"; then
  echo "::error::Unexpected native libraries in the APK."
  exit 1
fi
