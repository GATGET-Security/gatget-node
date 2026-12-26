#!/usr/bin/env python3
"""Guards the way to the release key (ADR 0033). Runs with every push.

    python3 -I tool/release/check_workflows.py [directory]

Only what is listed here is allowed in a workflow. It finds mistakes and what
somebody overlooked; whoever may change this file can also change the list.
"""
import re
import sys
from pathlib import Path

import yaml

folder = Path(sys.argv[1]) if len(sys.argv) > 1 else Path(__file__).resolve().parents[2] / ".github/workflows"
problems = []

SECRETS = ["ANDROID_KEYSTORE_BASE64", "ANDROID_KEYSTORE_PASSWORD", "ANDROID_KEY_ALIAS", "ANDROID_KEY_PASSWORD"]
# Everything that runs next to the key or the right to write.
SIGNING = [
    'tool/release/release.sh ready "$VERSION"',
    'tool/release/release.sh apk "$VERSION"',
    'tool/release/sign_apk.sh "$APK_DIR/app-release.apk" android/release-cert.sha256 "$APK_DIR/gatget-node-$VERSION.apk"',
    'tool/release/release.sh publish "$VERSION"',
]
# The job itself, without its steps.
SIGNING_JOB = {
    "name": "Sign and publish",
    "needs": ["plan", "ci", "android", "vpn", "proxmox", "docker", "sftp", "shares", "build"],
    "runs-on": "ubuntu-latest",
    "timeout-minutes": 20,
    "environment": "release",
    "permissions": {"contents": "write", "actions": "read"},
    "env": {
        "VERSION": "${{ needs.plan.outputs.version }}",
        "APK_SHA256": "${{ needs.build.outputs.sha256 }}",
        "VERSION_CODE": "${{ needs.build.outputs.version_code }}",
    },
}
EVENTS = {"push", "pull_request", "workflow_dispatch", "workflow_call"}
TOP = {"name", "run-name", "on", "permissions", "concurrency", "env", "jobs"}
JOB = {"name", "needs", "if", "runs-on", "timeout-minutes", "permissions", "outputs", "strategy", "env", "steps", "uses", "environment"}
STEP = {"id", "name", "if", "uses", "with", "env", "run"}
ENVIRONMENTS = {("release.yml", "release"): "release", ("release-process.yml", "approve"): "release-process"}
# The names of the required checks belong to these jobs alone.
CHECKS = {"Release process": ("release-process.yml", "result"), "Format · Analyze · Test": ("ci.yml", "check")}


def complain(text):
    problems.append(text)


def strings(node):
    if isinstance(node, dict):
        for key, value in node.items():
            yield from strings(key)
            yield from strings(value)
    elif isinstance(node, list):
        for value in node:
            yield from strings(value)
    else:
        yield str(node)


def keys(where, node, allowed):
    if not isinstance(node, dict):
        complain(f"{where}: is not written as a mapping")
        return {}
    for key in node:
        if key not in allowed:
            complain(f"{where}: '{key}' is not allowed")
    return node


def rights(where, node, allowed):
    if not isinstance(node, dict):
        return complain(f"{where}: list the permissions one by one")
    for key, value in node.items():
        if value != "read" and (key, value) not in allowed:
            complain(f"{where}: the permission '{key}: {value}' is not allowed")


def check(path):
    file = path.name
    if path.is_symlink() or not path.is_file() or not re.fullmatch(r"[a-z-]+\.yml", file):
        return complain(f"{file}: only plain .yml files belong here")
    text = path.read_text(encoding="utf-8")
    flow = keys(file, yaml.safe_load(text), TOP | {True})
    # YAML 1.1 reads the key `on` as a truth value.
    events = flow.get("on", flow.get(True))
    if not isinstance(events, dict):
        return complain(f"{file}: write the events as a mapping")
    allowed = {"push", "workflow_dispatch"} if file == "release.yml" else EVENTS | ({"release"} if file == "release-check.yml" else set())
    for event, options in events.items():
        if event not in allowed:
            complain(f"{file}: the event '{event}' is not allowed")
        if event == "push":
            branches = (options or {}).get("branches")
            if branches != ["main"] and (file == "release.yml" or branches != ["main", "claude/**"]):
                complain(f"{file}: must not start for the branches {branches}")
            if "tags" in (options or {}):
                complain(f"{file}: must not start for tags")
    if (flow.get("permissions") or {}).get("contents") != "read":
        complain(f"{file}: must begin with the permission 'contents: read'")
    rights(file, flow.get("permissions"), set())

    keys(f"{file}, env", flow.get("env") or {}, {"FLUTTER_VERSION", "DEFAULT_BRANCH"})

    signing = None
    for name, job in (flow.get("jobs") or {}).items():
        where = f"{file}, job {name}"
        job = keys(where, job, JOB)
        here = (file, name)
        if job.get("environment") != ENVIRONMENTS.get(here):
            complain(f"{where}: the environment '{job.get('environment')}' does not belong here")
        if "permissions" in job:
            rights(where, job["permissions"], {("contents", "write")} if here == ("release.yml", "release") else set())
        if job.get("name") in CHECKS and CHECKS[job["name"]] != here:
            complain(f"{where}: the name '{job['name']}' belongs to a required check")
        if "uses" in job and not re.fullmatch(r"\./\.github/workflows/[a-z-]+\.yml", str(job["uses"])):
            complain(f"{where}: calls '{job['uses']}'")
        if "uses" not in job and job.get("runs-on") != "ubuntu-latest":
            complain(f"{where}: runs on '{job.get('runs-on')}'")
        for step in job.get("steps") or []:
            step = keys(where, step, STEP)
            uses = step.get("uses")
            if uses is not None and not re.fullmatch(r"[A-Za-z0-9_.-]+(/[A-Za-z0-9_.-]+)+@[0-9a-f]{40}", str(uses)):
                complain(f"{where}: '{uses}' is not pinned to a commit")
        if here == ("release.yml", "release"):
            signing = job
    for check_name, (wanted, job) in CHECKS.items():
        if file == wanted and (flow.get("jobs") or {}).get(job, {}).get("name") != check_name:
            complain(f"{file}: the required check '{check_name}' is missing")

    if file == "release.yml":
        steps = (signing or {}).get("steps") or [{}]
        first, rest = steps[0], steps[1:]
        if {k: v for k, v in (signing or {}).items() if k != "steps"} != SIGNING_JOB:
            complain("release.yml: the job with the key differs from what it has to be")
        checkout = {"ref": "${{ github.sha }}", "persist-credentials": False}
        if not str(first.get("uses", "")).startswith("actions/checkout@") or first.get("with") != checkout or any("uses" in s for s in rest):
            complain("release.yml: the job with the key uses GitHub's checkout of this commit and no other action")
        if [str(s.get("run", "")).strip() for s in rest] != SIGNING[:1] + [DOWNLOAD] + SIGNING[2:]:
            complain("release.yml: the job with the key runs something else than it has to")
        expected = {name: "${{ secrets.%s }}" % name for name in SECRETS}
        token = {"GH_TOKEN": "${{ github.token }}"}
        for step in rest:
            wanted = expected if step.get("name") == "Sign" else token
            if step.get("env") != wanted or step.keys() - {"name", "env", "run"}:
                complain(f"release.yml: the step '{step.get('name')}' next to the key has other variables or conditions")
            elif wanted is expected:
                step["env"] = {}
    # What is left must not talk about them, however it is written.
    if any("secret" in s.lower() for s in strings(flow)):
        complain(f"{file}: secrets do not belong here")


DOWNLOAD = f"""dir=$(mktemp -d "$RUNNER_TEMP/apk.XXXXXX")
echo "APK_DIR=$dir" >> "$GITHUB_ENV"
gh run download "$GITHUB_RUN_ID" --repo "$GITHUB_REPOSITORY" --name apk-before-signing --dir "$dir"
APK_DIR=$dir {SIGNING[1]}"""

for entry in sorted(folder.iterdir()):
    check(entry)
if not (folder / "release.yml").is_file():
    complain("release.yml is missing")
for problem in problems:
    print(f"::error::{problem}")
if problems:
    sys.exit(1)
print("The workflows keep to the rules.")
