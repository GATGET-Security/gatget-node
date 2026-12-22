#!/usr/bin/env bash
# Makes the running throw-away emulator ready for a test: root, and no
# dialogs about programs of Android that are slow on a busy machine. Such a
# dialog about the app itself is still a failure: it is looked for in the log.
set -uo pipefail
adb="adb -s emulator-5554"
end=$((SECONDS + 120))
until $adb root >/dev/null 2>&1 && $adb wait-for-device && [ "$($adb shell id -u 2>/dev/null | tr -d '\r')" = 0 ]; do
  [ $SECONDS -lt $end ] || { echo "No root on the emulator."; exit 1; }
  sleep 3
done
# Android reads the first setting again when the second one changes.
$adb shell 'settings put global hide_error_dialogs 1; s=$(settings get system font_scale)
  settings put system font_scale 1.05; sleep 2
  [ "$s" = null ] && s=1.0; settings put system font_scale $s
  am broadcast -a android.intent.action.CLOSE_SYSTEM_DIALOGS' >/dev/null
