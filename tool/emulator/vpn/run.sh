#!/usr/bin/env bash
# The VPN scenarios of integration_test/vpn_test.dart on the running
# throw-away emulator, with WireGuard servers made here (docs/testing.md).
# Needs root on this machine: only for disposable runners.
set -euo pipefail
adb="adb -s emulator-5554"
out=$PWD/build/emulator; mkdir -p "$out"
dir=$(mktemp -d); chmod 755 "$dir"

# Somebody else's VPN app, signed with a key for this run.
sdk=${ANDROID_HOME:-$ANDROID_SDK_ROOT}
tools=$(ls -d "$sdk"/build-tools/* | sort -V | tail -1)
platform=$(ls -d "$sdk"/platforms/android-*/android.jar | sort -V | tail -1)
(
  cd tool/emulator/vpn/other
  "$tools/aapt2" link -o "$dir/other.apk" -I "$platform" --manifest AndroidManifest.xml
  mkdir "$dir/classes"
  javac -nowarn -source 11 -target 11 -classpath "$platform" -d "$dir/classes" $(find src -name '*.java')
  "$tools/d8" --min-api 24 --lib "$platform" --output "$dir" $(find "$dir/classes" -name '*.class')
)
(cd "$dir" && zip -qj other.apk classes.dex && "$tools/zipalign" -f 4 other.apk aligned.apk)
keytool -genkeypair -keystore "$dir/k" -storepass throwaway -keypass throwaway -alias k -keyalg RSA -validity 2 \
  -dname CN=throwaway 2>/dev/null
"$tools/apksigner" sign --ks "$dir/k" --ks-pass pass:throwaway "$dir/aligned.apk"

$adb root >/dev/null; $adb wait-for-device
$adb install -r "$dir/aligned.apk"
$adb reverse tcp:8099 tcp:8099
$adb shell "settings put secure show_ime_with_hard_keyboard 0; settings put global window_animation_scale 0"

dart=$(dirname "$(readlink -f "$(command -v flutter)")")/cache/dart-sdk/bin/dart
"$dart" compile kernel tool/emulator/vpn/home_server.dart -o "$dir/home.dill" >/dev/null
mkdir "$dir/lab"
sudo env "PATH=$PATH" python3 tool/emulator/vpn/lab.py "$dir/lab" "$dart" "$dir/home.dill" >"$out/lab.log" 2>&1 &
trap 'sudo pkill -INT -f "vpn/[l]ab.py" || true' EXIT
for _ in $(seq 60); do [ -f "$dir/lab/cafe.requests" ] && grep -q ready "$out/lab.log" && break; sleep 1; done
grep -q ready "$out/lab.log" || { cat "$out/lab.log"; exit 1; }

$adb logcat -c || true
status=0
flutter test integration_test/vpn_test.dart -d emulator-5554 --reporter expanded || status=$?
$adb logcat -d -t 6000 >"$out/logcat.txt" || true
$adb exec-out screencap -p >"$out/last.png" || true
$adb shell 'ip rule; ip -4 addr; dumpsys connectivity | head -80' >"$out/network.txt" || true
# No key may ever appear in the log of the device.
if grep -qE "PrivateKey|private_key|$(sudo cat "$dir/lab/home.psk" | cut -c1-20 | sed 's/[+/]/./g')" "$out/logcat.txt"; then
  echo "::error::A key is in the log of the device."; status=1
fi
[ $status = 0 ] || tail -60 "$out/lab.log"
exit $status
