#!/usr/bin/env python3
"""Black-box check of a release APK on a throw-away emulator.

    tool/emulator/smoke.py <apk> <output-dir>

The other emulator tests run a debug build from the inside. This one uses the
shrunk release build like a person does: touch, back key, rotation, killed
process, device PIN. It sets a PIN on the device and wipes the app, so it
only talks to emulator-5554. English system language, demo data only.
"""

import html
import json
import pathlib
import re
import subprocess
import sys
import time
import xml.etree.ElementTree as ET

APK, OUT = sys.argv[1], pathlib.Path(sys.argv[2])
APP, PIN = "dev.gatget.node", "2580"
OUT.mkdir(parents=True, exist_ok=True)
shots = 0


def adb(*args, check=True, binary=False):
    r = subprocess.run(["adb", "-s", "emulator-5554", *args], capture_output=True, timeout=180)
    if check and r.returncode:
        raise SystemExit(f"adb {' '.join(args)}: {r.stderr.decode()}{r.stdout.decode()}")
    return r.stdout if binary else r.stdout.decode(errors="replace")


def shell(cmd, check=True):
    return adb("shell", cmd, check=check)


def nodes():
    """Everything a screen reader can see: (text, bounds, attributes)."""
    shell("uiautomator dump /sdcard/ui.xml", check=False)
    raw = adb("exec-out", "cat", "/sdcard/ui.xml", check=False)
    try:
        root = ET.fromstring(raw)
    except ET.ParseError:
        return []
    out = []
    for n in root.iter("node"):
        text = " ".join(x for x in (n.get("text"), n.get("content-desc"), n.get("hint")) if x)
        if n.get("class", "").endswith("EditText"):  # Its label is not in the dump.
            text = f"{text} [field]".strip()
        box = [int(v) for v in re.findall(r"\d+", n.get("bounds", ""))]
        if len(box) == 4 and box[2] > box[0] and box[3] > box[1]:
            out.append((text, box, n.attrib))
    return out


def find(pattern, screen=None):
    # The smallest match: a container can carry the texts of its children.
    hits = [n for n in (nodes() if screen is None else screen) if re.search(pattern, n[0])]
    return min(hits, key=lambda n: (n[1][2] - n[1][0]) * (n[1][3] - n[1][1]), default=None)


def wait(pattern, seconds=40):
    end = time.time() + seconds
    while True:
        screen = nodes()
        hit = find(pattern, screen)
        if hit:
            return hit
        slow = find("isn't responding", screen)
        if slow and "GATGET" not in slow[0] and (button := find("^Wait$", screen)):
            # Some program of Android, on a busy machine.
            x1, y1, x2, y2 = button[1]
            shell(f"input tap {(x1 + x2) // 2} {(y1 + y2) // 2}")
        if time.time() > end:
            shot("missing")
            raise SystemExit(f"not found: {pattern}\non screen: {[n[0] for n in screen if n[0]]}")
        time.sleep(1)


def tap(pattern, seconds=40, scroll=False):
    if scroll:
        scroll_to(pattern)
    # Pages and sheets slide in: only what stays in its place can be hit.
    box = wait(pattern, seconds)[1]
    for _ in range(10):
        time.sleep(0.5)
        now = wait(pattern, seconds)[1]
        if now == box:
            break
        box = now
    x1, y1, x2, y2 = box
    shell(f"input tap {(x1 + x2) // 2} {(y1 + y2) // 2}")
    time.sleep(1.5)


def tab(name):
    # A number on the symbol is read out before the name.
    tap(rf"(?:^|\n){name}\nTab \d")
    selected = [n[0] for n in nodes() if n[2].get("selected") == "true"]
    print(f"  tab {name}, selected: {selected}", flush=True)


def scroll_to(pattern):
    for _ in range(12):
        if find(pattern):
            return
        shell("input swipe 500 1400 500 800 400")
        time.sleep(1)
    wait(pattern, 1)


def shot(name):
    global shots
    shots += 1
    (OUT / f"{shots:02}-{name}.png").write_bytes(adb("exec-out", "screencap", "-p", binary=True))


def start():
    shell(f"am start -W -n {APP}/.MainActivity")


def hide_keyboard():
    if "mInputShown=true" in shell("dumpsys input_method"):
        shell("input keyevent 4")
        time.sleep(1)


def step(text):
    print(f"[{time.strftime('%H:%M:%S')}] {text}", flush=True)


def enter_pin():
    wait(r"\[field\]")  # Android's question can take a while.
    time.sleep(2)
    shell(f"input text {PIN}")
    time.sleep(1)
    shell("input keyevent 66")
    time.sleep(2)


step("fresh install")
shell("wm size 1080x2220; wm density 420")
adb("uninstall", APP, check=False)
adb("install", APK)
subprocess.run([str(pathlib.Path(__file__).with_name("prepare.sh"))], check=True, timeout=300)
adb("logcat", "-c", check=False)
start()
wait("Try the demo")
shot("welcome")
tap("Try the demo")
wait("Homeserver|Overview")
shot("overview")

step("tabs")
for name, sign in [("Systems", "Fileserver"), ("Maintenance", "Fileserver|Check"), ("Terminal", "Shell on pve"),
                  ("Data", "Quick access")]:
    tab(name)
    wait(sign)
    shot(name.lower())

step("halves of a view: by tap, by swipe, and still there after another view")
tab("Storage")
wait("rpool")
shot("storage")
tab("Maintenance")
tab("Backups")
wait("Nightly backup|pbs-offsite")
shot("backups")
shell("input swipe 200 1200 950 1200 150")
wait("Fileserver|Check")
tab("Data")
wait("rpool")
tab("Files")
wait("Quick access")

step("overview: hide a card, bring it back")
tab("Overview")
scroll_to("^Customize overview")
tap("^Customize overview")
wait("^Restore default layout")
shot("customize")
tap("^Show Load")
tap("^Restore default layout")
shell("input keyevent 4")
time.sleep(1)

step("terminal: typing, full screen, back key")
tab("Terminal")
tap("Shell on pve")
time.sleep(3)
shell("input text uptime")
shell("input keyevent 66")
time.sleep(1)
shot("shell")
hide_keyboard()
tap("Full screen")
if find("^Got it$"):  # Android explains full screen once per app.
    tap("^Got it$")
hide_keyboard()
shot("full-screen")
shell("input keyevent 4")
wait("Full screen")
hide_keyboard()

step("deleting needs the typed id, with the keyboard of the device")
tab("Systems")
tap("Windows 11")
wait("VM 201")
tap("^Actions")
scroll_to(r"^Delete\b")
tap(r"^Delete\b")
wait(r"\[field\]")
time.sleep(2)
shell("input text 20")
time.sleep(1)
if find("^Delete permanently")[2].get("enabled") != "false":
    raise SystemExit("half an id is enough to delete")
shell("input text 1")
wait(r"^201 \[field\]")
shot("delete")
hide_keyboard()
tap("^Delete permanently", scroll=True)
wait("Completed successfully")
shot("deleted")
tap("^Close$")
tab("Systems")
wait("Fileserver")
if find("VM 201"):
    raise SystemExit("the deleted VM is still listed")

step("rotation keeps the page")
tab("Systems")
tap("Fileserver")
wait("Actions")
shell("settings put system accelerometer_rotation 0; settings put system user_rotation 1")
time.sleep(3)
wait("Fileserver")
shot("landscape")
shell("settings put system user_rotation 0")
time.sleep(3)
wait("Actions")

step("back leads out, a second one leaves the app")
for _ in range(6):
    if APP not in shell("dumpsys activity activities | grep -E 'topResumedActivity|mResumedActivity'", check=False):
        break
    shell("input keyevent 4")
    time.sleep(1)
else:
    raise SystemExit("back never leaves the app")

step("a killed process keeps its data")
shell(f"am force-stop {APP}")
start()
wait("Homeserver|Overview")
if find("Try the demo"):
    raise SystemExit("the demo server is gone after a restart")

step("app lock with the PIN of the device")
shell(f"locksettings set-pin {PIN}")
tap("Settings")
scroll_to("App lock")
tap("App lock")
enter_pin()
scroll_to("^Lock after")  # Only there while the lock is on.
shot("lock-on")
shell(f"am force-stop {APP}")
start()
time.sleep(4)
if find("Fileserver|Homeserver"):
    raise SystemExit("content is visible before unlocking")
shot("locked")
enter_pin()
wait("Homeserver|Overview")
shot("unlocked")
shell(f"locksettings clear --old {PIN}")

step("the clock of Android synchronises without a screen")
# The entry for that is only found in the shrunk build if it was kept there. A
# pair whose folders are gone is enough: the run says so in its history.
data, pair = f"/data/data/{APP}", "smoke"
prefs, runs = f"{data}/shared_prefs/FlutterSharedPreferences.xml", f"{data}/files/sync/{pair}.runs.json"
shell(f"pm clear {APP}")
start()
tap("Start without Proxmox")
wait("Overview")
shell(f"am force-stop {APP}")
value = json.dumps([{"id": pair, "name": "Smoke", "left": {"host": "gone", "path": "/"},
                     "right": {"host": "gone-too", "path": "/"}, "schedule": {"minutes": 60, "unmetered": False}}])
line = f'<string name="flutter.sync.pairs">{html.escape(value)}</string>'
xml = shell(f"cat {prefs}")
if "</map>" not in xml:
    raise SystemExit(f"unexpected settings: {xml}")
(OUT / "prefs.xml").write_text(xml.replace("</map>", f"{line}</map>"))
adb("push", str(OUT / "prefs.xml"), "/data/local/tmp/prefs.xml")
shell(f"cat /data/local/tmp/prefs.xml > {prefs}")  # Keeps the owner of the file.
start()
wait("Overview")
for _ in range(20):
    job = re.search(rf"JOB #\w+/(\d+):.*{re.escape(APP)}/\S*SyncJobService", shell("dumpsys jobscheduler"))
    if job:
        break
    time.sleep(1)
else:
    raise SystemExit("nothing was planned")
# Without the app, as at night. A forced stop would take the job along.
shell("input keyevent 3")
time.sleep(3)
shell(f"am kill {APP}")
time.sleep(2)
if shell(f"pidof {APP}", check=False).strip():
    raise SystemExit("the app still runs")
# Android may have run it already, as soon as it was planned. That is not
# proof enough: the app was open then.
shell(f"rm -f {runs}")
print("  " + shell(f"cmd jobscheduler run -f {APP} {job[1]}").strip(), flush=True)
for _ in range(60):
    ran = shell(f"cat {runs}", check=False)
    if '"scheduled":true' in ran:
        break
    time.sleep(1)
else:
    raise SystemExit("it never ran:\n" + shell("logcat -d | grep -iE 'flutter|jobs' | tail -40", check=False))
print(f"  {ran.strip()}", flush=True)

step("log")
log = adb("logcat", "-d")
(OUT / "logcat.txt").write_text(log)
bad = [x for x in log.splitlines() if re.search(rf"FATAL EXCEPTION|E/flutter|E flutter|ANR in {APP}|Fatal signal", x)]
if bad:
    raise SystemExit("errors in the log:\n" + "\n".join(bad[:20]))
print("ok")
