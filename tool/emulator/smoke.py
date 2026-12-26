#!/usr/bin/env python3
"""Black-box check of a release APK on a throw-away emulator.

    tool/emulator/smoke.py <apk> <output-dir>

The other emulator tests run a debug build from the inside. This one uses the
shrunk release build like a person does: touch, back key, rotation, killed
process, device PIN. It sets a PIN on the device and wipes the app, so it
only talks to emulator-5554. English system language, demo data and an SSH
server made for the run (needs Docker).
"""

import atexit
import hashlib
import html
import json
import os
import pathlib
import re
import subprocess
import sys
import tempfile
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

step("the clock of Android moves files without the app")
# Set up like a person does it: a throw-away SSH server on this computer, its
# password in the key store of the device, and a folder from Android's dialog.
work = pathlib.Path(tempfile.mkdtemp())
SSH, FOLDER, THERE = "gn-ssh-smoke", "/sdcard/Documents/gatget-smoke", "/home/tester/sync"
atexit.register(subprocess.run, ["docker", "rm", "-f", "-v", SSH], capture_output=True)
subprocess.run([str(pathlib.Path(__file__).parents[1] / "sftp/disposable_ssh.sh"), SSH, str(work / "ssh")], check=True, timeout=300)
login = dict(x.split("=", 1) for x in (work / "ssh/server.env").read_text().splitlines() if "=" in x)


def server(cmd):
    r = subprocess.run(["docker", "exec", SSH, "bash", "-ec", cmd], capture_output=True, text=True, timeout=60)
    if r.returncode:
        raise SystemExit(f"{cmd}: {r.stderr}")
    return r.stdout


def fields():
    return sorted((n for n in nodes() if n[0].endswith("[field]")), key=lambda n: (n[1][1] // 60, n[1][0]))


def fill(which, text, was=""):
    """Types into a field that holds `was`, or into the one for a secret."""
    secret = which == "password"
    for _ in range(6):
        time.sleep(1)
        found = [n for n in fields() if n[2].get("password") == "true"] if secret else fields()
        if not found:
            break
        x1, y1, x2, y2 = found[0 if secret else which][1]
        if secret:  # The app reports its whole card: the field is below the switch.
            y1 = wait("^Remember password")[1][3]
            y2 = y1 + 180
        shell(f"input tap {(x1 + x2) // 2} {(y1 + y2) // 2}")
        time.sleep(1.5)
        # The page moves with the keyboard: only what has the focus counts.
        now = next((n for n in fields() if n[2].get("focused") == "true"), None)
        if now and (now[2].get("password") == "true") == secret and now[0].startswith(was):
            if was:
                shell("input keyevent 123" + " 67" * len(was))
            shell(f"input text {text}")
            time.sleep(1)
            return hide_keyboard()
        print(f"  not in field {which} but in {now and now[0]}", flush=True)
        hide_keyboard()
    shot("not-filled")
    raise SystemExit(f"cannot fill {which}: {[(n[0], n[1], n[2].get('focused')) for n in nodes() if n[0]]}")


def sums(run, folder):
    """The content of each file, without what the app keeps for itself."""
    out = run(f"cd {folder} && find . -type f -not -path './.gatget-removed/*' -exec sha256sum {{}} +")
    return {name[2:]: sum_ for sum_, name in (x.split(None, 1) for x in out.splitlines())}


server(f"install -d -o tester -g tester {THERE}")
shell(f"rm -rf {FOLDER}; mkdir -p {FOLDER}")
shell(f"pm clear {APP}")
start()
tap("Start without Proxmox")
wait("Overview")
tap("^Add connection")
tap("^SSH server")
wait("Host name or IP address|^Connection")
tap("^Remember password")
fill("password", login["PASSWORD"])
fill(0, "10.0.2.2")
fill(1, "tester", was="root")
fill(2, login["PORT_2222"], was="22")
shot("ssh-form")
tap("^Save$", scroll=True)
wait(re.escape(login["FINGERPRINT"]))
tap("^Trust and connect")
wait(r"^sync\b")  # What the server has in the home folder.
shot("ssh-files")
tab("Overview")
tap("^Add connection")
tap("^Folder on this phone")
tap(f"^{FOLDER.rsplit('/', 1)[1]}")
tap("(?i)^use this folder")
tap("(?i)^allow$")
time.sleep(5)
shot("phone-folder")

# The pair itself goes into the settings of the app by hand.
prefs = f"/data/data/{APP}/shared_prefs/FlutterSharedPreferences.xml"
history = f"/data/data/{APP}/files/sync/smoke.runs.json"
shell(f"am force-stop {APP}")
xml = shell(f"cat {prefs}")
saved = {n.get("name"): n.text for n in ET.fromstring(xml).iter("string")}
if any(login["PASSWORD"] in x for x in saved.values()):
    raise SystemExit("the password is in the settings")
ids = [json.loads(saved[f"flutter.{k}"])[0]["id"] for k in ("files.shares", "ssh.hosts")]
pair = {"id": "smoke", "name": "Smoke", "left": {"host": ids[0], "path": "/"}, "right": {"host": ids[1], "path": THERE},
        "rules": {"direction": "both"}, "schedule": {"minutes": 60, "unmetered": False}}
line = f'<string name="flutter.sync.pairs">{html.escape(json.dumps([pair]))}</string>'
(work / "prefs.xml").write_text(xml.replace("</map>", f"{line}</map>"))
adb("push", str(work / "prefs.xml"), "/data/local/tmp/prefs.xml")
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
# Android may run it at once, with nothing to do yet. A forced stop would take
# the job along.
shell("input keyevent 3")


def without_app():
    for _ in range(30):
        time.sleep(2)
        shell(f"am kill {APP}")
        if not shell(f"pidof {APP}", check=False).strip():
            return
    raise SystemExit("the app still runs")


def by_clock():
    """One run by Android with the app gone, and what the history says of it."""
    without_app()
    shell(f"rm -f {history}")  # Otherwise it would not be due yet.
    print("  " + shell(f"cmd jobscheduler run -f {APP} {job[1]}").strip(), flush=True)
    for _ in range(90):
        ran = shell(f"cat {history}", check=False)
        if ran.strip().endswith("]"):
            print(f"  {ran.strip()}", flush=True)
            return json.loads(ran)[0]
        time.sleep(1)
    raise SystemExit("it never ran:\n" + shell("logcat -d | grep -iE 'flutter|jobs' | tail -40", check=False))


def expect(run, right, left):
    report = run.get("report") or {}
    if (run.get("scheduled"), run.get("stop"), report.get("toRight"), report.get("toLeft"), report.get("deleted"),
            report.get("trouble")) != (True, None, right, left, 0, None):
        raise SystemExit(f"unexpected run: {run}")


without_app()
# Nothing of this was there while the app was open.
(work / "large.bin").write_bytes(os.urandom(6 << 20))
adb("push", str(work / "large.bin"), f"{FOLDER}/large.bin")
shell(f"mkdir '{FOLDER}/sub dir'; echo one > '{FOLDER}/sub dir/Größe.txt'; echo two > {FOLDER}/change.txt")
server(f"cd {THERE}; mkdir back; head -c 300000 /dev/urandom > back/server.bin; chown -R tester:tester .")
expect(by_clock(), right=3, left=1)
here, there = sums(shell, FOLDER), sums(server, THERE)
if here != there or len(here) != 4 or here["large.bin"] != hashlib.sha256((work / "large.bin").read_bytes()).hexdigest():
    raise SystemExit(f"not the same:\n{here}\n{there}")
# A change arrives, and what is gone on one side is not deleted on the other.
shell(f"echo changed >> {FOLDER}/change.txt")
server(f"rm {THERE}/back/server.bin")
expect(by_clock(), right=1, left=0)
here, there = sums(shell, FOLDER), sums(server, THERE)
if here.pop("back/server.bin", None) is None or here != there or server(f"cat {THERE}/change.txt") != "two\nchanged\n":
    raise SystemExit(f"not the same after a change:\n{here}\n{there}")
if left := server(f"find {THERE} -name '*.gatget.*'") + shell(f"find {FOLDER} -name '*.gatget.*'"):
    raise SystemExit(f"left behind: {left}")
print(f"  the same on both sides: {sorted(here)}", flush=True)

step("log")
log = adb("logcat", "-d")
(OUT / "logcat.txt").write_text(log)
bad = [x for x in log.splitlines() if re.search(rf"FATAL EXCEPTION|E/flutter|E flutter|ANR in {APP}|Fatal signal", x)]
if bad:
    raise SystemExit("errors in the log:\n" + "\n".join(bad[:20]))
print("ok")
