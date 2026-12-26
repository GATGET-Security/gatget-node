#!/usr/bin/env bash
# Runs integration_test/ on the running throw-away emulator (docs/testing.md).
#
#   tool/emulator/flows.sh <locale> <WxH> <density> <font-scale>
#
# It changes settings of the device and wipes the data of the app: never use
# it with a real phone attached. Certificates are made here, for this run.
set -euo pipefail
locale=$1 size=$2 density=$3 font=$4
adb="adb -s emulator-5554"

restart_android() {
  $adb shell "setprop ctl.restart zygote"
  sleep 8
  local end=$((SECONDS + 180))
  until [ "$(timeout 20 $adb shell getprop sys.boot_completed | tr -d '\r')" = 1 ] &&
    timeout 20 $adb shell pm path android >/dev/null 2>&1; do
    [ $SECONDS -lt $end ] || { echo "The emulator did not come back."; exit 1; }
    sleep 2
  done
}

tool/emulator/prepare.sh
$adb shell "setprop persist.sys.locale $locale"
restart_android
$adb shell "wm size $size; wm density $density; settings put system font_scale $font; settings put global hide_error_dialogs 1"
$adb shell "settings put global window_animation_scale 0; settings put secure show_ime_with_hard_keyboard 0"
sleep 3
$adb shell "getprop ro.build.version.release; getprop persist.sys.locale; wm size; wm density"
# Android quietly limits the size to twice that of the emulated screen.
[ "$($adb shell wm size | tr -d '\r' | awk 'END { print $NF }')" = "$size" ] || { echo "The screen is not $size."; exit 1; }

dir=$(mktemp -d); trap 'rm -rf "$dir"' EXIT
for i in 0 1; do
  openssl req -x509 -newkey rsa:2048 -nodes -days 30 -subj "/CN=gatget-test-$i" \
    -keyout "$dir/$i.key" -out "$dir/$i.crt" 2>/dev/null
done
pki=$({ cat "$dir/0.crt" "$dir/0.key"; printf '#'; cat "$dir/1.crt" "$dir/1.key"; } | base64 -w0)

$adb logcat -c || true
# On Android 7 "adb install" sometimes never returns, always before the app was
# on the device. A second one often hangs as well, so Android starts anew in
# between. Only that is tried again, once: as soon as a test has begun, its
# result counts, whatever it is.
stuck_after=${GN_STUCK_AFTER:-180} stuck=
run_flows() {
  local log=$dir/flows.log built="" pid shown
  : >"$log"
  flutter test integration_test/app_test.dart -d emulator-5554 --dart-define="GN_TEST_PKI=$pki" --reporter expanded \
    >"$log" 2>&1 &
  pid=$!
  tail -n +1 -f --pid=$pid "$log" & shown=$!
  while kill -0 $pid 2>/dev/null; do
    if grep -aqE '^[0-9:]+ \+[0-9]+( -[0-9]+)?: ' <(grep -av ': loading ' "$log"); then break; fi
    if [ -z "$built" ] && grep -aq 'Built build/' "$log"; then built=$SECONDS; fi
    if [ -n "$built" ] && [ $((SECONDS - built)) -ge "$stuck_after" ]; then
      kill $pid; wait $pid 2>/dev/null || true; wait $shown || true
      stuck=1
      return 1
    fi
    sleep 1
  done
  local result=0
  wait $pid || result=$?
  wait $shown || true
  return $result
}

status=0
run_flows || status=$?
if [ -n "$stuck" ]; then
  echo "::warning::The installation did not end and no test had begun. Once more."
  adb kill-server || true
  timeout 60 adb start-server
  timeout 60 $adb wait-for-device
  restart_android
  sleep 3
  status=0
  run_flows || status=$?
fi
mkdir -p build/emulator
$adb logcat -d -t 3000 >build/emulator/logcat.txt || true
$adb exec-out screencap -p >build/emulator/last.png || true
if grep -a "ANR in dev.gatget.node" build/emulator/logcat.txt; then status=1; fi
exit $status
