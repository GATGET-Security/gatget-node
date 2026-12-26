#!/usr/bin/env bash
# Tests release.sh in a throw-away repository, against an imitation of `gh`
# that keeps its state in files. Needs git and jq, no network.
set -euo pipefail

here=$(cd "$(dirname "$0")" && pwd)
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
export STATE=$tmp/state GITHUB_REPOSITORY=example/app GITHUB_REF=refs/heads/main DEFAULT_BRANCH=main
export GITHUB_OUTPUT=$tmp/output RETRY_SECONDS=0 GITHUB_STEP_SUMMARY=$tmp/summary VERSION_CODE=42 PATH="$tmp/bin:$PATH"

mkdir -p "$tmp/bin" "$tmp/repo/android" "$tmp/apk"
cat > "$tmp/bin/gh" <<'GH'
#!/usr/bin/env bash
# tags: "<tag> <commit>", releases.json: as the API lists them, workflows-<ref>
set -euo pipefail
sum() { sha256sum "$1" | cut -d' ' -f1; }
[ ! -e "$STATE/down" ] || { echo "HTTP 502" >&2; exit 1; }
if [ "$1 $2" = "release create" ]; then
  tag=$3; shift 3
  files=() target= draft=false pre=false title= notes=
  while [ $# -gt 0 ]; do
    case "$1" in
      --draft) draft=true ;; --prerelease) pre=true ;;
      --repo) shift ;; --target) target=$2; shift ;; --title) title=$2; shift ;; --notes-file) notes=$2; shift ;;
      -*) echo "unknown $1" >&2; exit 1 ;;
      *) files+=("$1") ;;
    esac
    shift
  done
  cp "$notes" "$STATE/notes"
  [ ! -e "$STATE/wrong-target" ] || target=main
  [ ! -e "$STATE/no-pre" ] || pre=false
  assets='[]'
  for f in "${files[@]}"; do
    cp "$f" "$STATE/assets/"
    assets=$(jq -c --arg n "$f" --arg d "sha256:$(sum "$f")" '. + [{name: $n, digest: $d}]' <<< "$assets")
  done
  jq -c --arg t "$tag" --arg c "$target" --arg n "$title" --argjson d $draft --argjson p $pre --argjson a "$assets" \
    '. + [{id: (length + 1), tag_name: $t, target_commitish: $c, name: $n, draft: $d, prerelease: $p, immutable: true, assets: $a}]' "$STATE/releases.json" > "$STATE/r" && mv "$STATE/r" "$STATE/releases.json"
  exit
fi
if [ "$1 $2" = "release download" ]; then cp "$STATE"/assets/* "$7/"; exit; fi
[ "$1" = api ] || { echo "unknown: $*" >&2; exit 1; }; shift
method=GET query=. path=
while [ $# -gt 0 ]; do
  case "$1" in
    --paginate) ;;
    -X) method=$2; shift ;;
    --jq) query=$2; shift ;;
    -F) [ "$2" = draft=false ] || exit 1; shift ;;
    -*) echo "unknown $1" >&2; exit 1 ;;
    *) path=${1#repos/example/app/} ;;
  esac
  shift
done
echo "$method $path" >> "$STATE/log"
change() { jq -c --argjson id "${path#releases/}" "$1" "$STATE/releases.json" > "$STATE/r" && mv "$STATE/r" "$STATE/releases.json"; }
case "$method $path" in
  "DELETE releases/"*) change 'map(select(.id != $id))'; exit ;;
  "PATCH releases/"*) # Publishing makes the tag.
    [ ! -e "$STATE/refused" ] || { echo "HTTP 422" >&2; exit 1; }
    change 'map(if .id == $id then .draft = false else . end)'
    jq -r --argjson id "${path#releases/}" '.[] | select(.id == $id) | "\(.tag_name) \(.target_commitish)"' "$STATE/releases.json" >> "$STATE/tags"
    json=$(jq --argjson id "${path#releases/}" '.[] | select(.id == $id) | .html_url = "https://example.invalid/r"' "$STATE/releases.json")
    [ ! -e "$STATE/lost" ] || { echo "HTTP 502" >&2; exit 1; } ;;
  "GET git/matching-refs/tags/v") # Like GitHub: everything that starts so.
    json=$(jq -Rn '[inputs | split(" ") | {ref: ("refs/tags/" + .[0])}]' < "$STATE/tags") ;;
  "GET releases?"*) json=$(cat "$STATE/releases.json") ;;
  "GET releases/tags/"*) json=$(jq -e --arg t "${path#releases/tags/}" 'map(select(.tag_name == $t and .draft == false)) | .[0] // empty' "$STATE/releases.json") ;;
  "GET contents/.github/workflows?ref="*) json=$(cat "$STATE/workflows-${path#*=}") ;;
  "GET commits/"*) sha=$(awk -v t="${path#commits/}" '$1 == t { print $2 }' "$STATE/tags"); [ -n "$sha" ]; json="{\"sha\": \"$sha\"}" ;;
  "GET actions/workflows/release.yml/runs?"*) json=$(jq -c --arg c "${path##*head_sha=}" '{workflow_runs: map(select(.head_sha == $c))}' "$STATE/runs.json") ;;
  "GET actions/runs/"*) run=${path#actions/runs/}; json=$(jq -c --argjson id "${run%%/*}" '{jobs: [.[] | select(.id == $id) | .jobs[]]}' "$STATE/runs.json") ;;
  "GET environments/"* | "GET rules/"* | "GET rulesets"* | "GET immutable-releases") json=$(jq -e --arg p "$path" '.[$p]' "$STATE/settings.json") || { echo "HTTP 404" >&2; exit 1; } ;;
  *) echo "unknown: $method $path" >&2; exit 1 ;;
esac
jq -r "$query" <<< "$json"
GH
cat > "$tmp/bin/apksigner" <<'SIGNER'
#!/usr/bin/env bash
echo "Signer #1 certificate SHA-256 digest: $(cat "$STATE/signer")"
SIGNER
cat > "$tmp/bin/aapt2" <<'AAPT'
#!/usr/bin/env bash
cat "$STATE/badging"
AAPT
chmod +x "$tmp/bin/"*
export APKSIGNER=$tmp/bin/apksigner AAPT2=$tmp/bin/aapt2

cd "$tmp/repo"
mkdir -p tool/release && cp "$here/release.sh" "$here/verify_apk_cert.sh" tool/release/ && echo beta > tool/release/channel
printf 'name: app\nversion: 0.8.0+1\n' > pubspec.yaml
printf '# Changelog\n\n## [0.8.0] – today\n\nNew things.\n\n## [0.7.0]\n\nOld things.\n' > CHANGELOG.md
pin=$(printf 'a%.0s' $(seq 64)); echo "$pin" > android/release-cert.sha256
APK_SHA256=$(echo apk | sha256sum | cut -d' ' -f1); export APK_SHA256 APK_DIR=$tmp/apk
git init -q -b main . && git add . && git -c user.name=t -c user.email=t@example.invalid commit -qm "The commit"
GITHUB_SHA=$(git rev-parse HEAD); export GITHUB_SHA

settings='{
  "environments/release": {"deployment_branch_policy": {"custom_branch_policies": true}, "protection_rules": [{"type": "branch_policy"}]},
  "environments/release/deployment-branch-policies": {"branch_policies": [{"type": "branch", "name": "main"}]},
  "environments/release-process": {"protection_rules": [{"type": "required_reviewers", "reviewers": [{}]}]},
  "rules/branches/main": [{"type": "deletion"}, {"type": "non_fast_forward"}, {"type": "pull_request"},
    {"type": "required_status_checks", "parameters": {"required_status_checks": [{"context": "Release process", "integration_id": 15368}, {"context": "Format · Analyze · Test", "integration_id": 15368}]}}],
  "rulesets": [{"id": 1, "target": "branch", "enforcement": "active"}, {"id": 2, "target": "tag", "enforcement": "active"}],
  "rulesets/2": {"conditions": {"ref_name": {"include": ["refs/tags/v*"], "exclude": []}}, "rules": [{"type": "update"}, {"type": "deletion"}]}
}'
fresh() {
  rm -rf "$STATE"; mkdir -p "$STATE/assets"
  echo '[]' | tee "$STATE/releases.json" > "$STATE/runs.json"; : > "$STATE/tags"; : > "$STATE/log"; echo "$pin" > "$STATE/signer"
  echo "$settings" > "$STATE/settings.json"
  echo "package: name='dev.gatget.node' versionCode='42' versionName='0.8.0' platformBuildVersionName='16'" > "$STATE/badging"
  echo '[{"path": "a.yml", "sha": "1"}]' | tee "$STATE/workflows-main" > "$STATE/workflows-$GITHUB_SHA"
  : > "$GITHUB_STEP_SUMMARY"; : > "$GITHUB_OUTPUT"
  rm -rf "$APK_DIR"; mkdir "$APK_DIR"; echo apk > "$APK_DIR/app-release.apk"
}
without() { fresh; jq "$1" <<< "$settings" > "$STATE/settings.json"; }
n=0
passes() { n=$((n + 1)); if ! out=$("${@:2}" 2>&1); then echo "FAILED: $1"; echo "$out"; exit 1; fi; echo "ok  $1"; }
refuses() { # <what> <part of the message> <command…>
  n=$((n + 1))
  if out=$("${@:3}" 2>&1); then echo "NOT REFUSED: $1"; echo "$out"; exit 1; fi
  grep -qF -- "$2" <<< "$out" || { echo "OTHER REASON: $1"; echo "$out"; exit 1; }
  echo "ok  refuses $1"
}
release() { tool/release/release.sh "$@"; }
planned() { [ "$(cat "$GITHUB_OUTPUT")" = "$1" ]; }
version() { sed -i "s/^version: .*/version: $1+9/" pubspec.yaml; sed -i "0,/^## \[.*/s//## [$1] – today/" CHANGELOG.md; }

fresh
passes "a new version" release plan
passes "and says which" planned version=0.8.0
refuses "another branch" "Start this workflow from the branch main" env GITHUB_REF=refs/heads/other tool/release/release.sh plan
refuses "another commit" "not the commit" env GITHUB_SHA=0000 tool/release/release.sh plan
refuses "a version that is none" "must look like" release ready '0.8.0; ls'
refuses "a second line" "must look like" release ready $'0.8.0\nx'
echo "v0.8.0-beta.1 1" > "$STATE/tags"
passes "the version after its beta" release plan
echo "v0.8.0 1" > "$STATE/tags"; : > "$GITHUB_OUTPUT"
refuses "a tag without a release" "" release plan
refuses "an existing tag before signing" "exists already" release ready 0.8.0
echo '[{"id": 1, "tag_name": "v0.8.0", "draft": false}]' > "$STATE/releases.json"
passes "nothing to do for a released version" release plan
passes "and plans nothing" planned ''
fresh; echo "v0.10.0 1" > "$STATE/tags"
refuses "a version older than the newest" "older than v0.10.0" release plan
refuses "it also when a former run is repeated" "older than v0.10.0" release ready 0.8.0
echo "vtest 1" > "$STATE/tags"
passes "a tag that is no version does not matter" release plan
fresh; sed -i 's/New things.//' CHANGELOG.md
refuses "a version without changes" "has no section" release plan
git checkout -q .
fresh; touch "$STATE/down"
refuses "when GitHub does not answer" "HTTP 502" release plan
refuses "when GitHub does not answer, before signing" "HTTP 502" release ready 0.8.0

for way in plan ready; do
  without '."environments/release".deployment_branch_policy = null'
  refuses "a key for every branch ($way)" "selected branches only" release $way 0.8.0
  without '."environments/release/deployment-branch-policies".branch_policies += [{"type": "tag", "name": "v*"}]'
  refuses "a key for tags ($way)" "no tags" release $way 0.8.0
done
without 'del(."environments/release-process")'
refuses "a release process without the owner" "needs the owner" release plan
without '."environments/release-process".protection_rules = []'
refuses "one without reviewers" "needs the owner" release plan
without '."rules/branches/main" |= map(select(.type != "pull_request"))'
refuses "pushes straight to main" "rules for main" release plan
without '."rules/branches/main"[3].parameters.required_status_checks |= .[1:]'
refuses "a main without the check of the release process" "required checks" release plan
without '."rulesets/2".rules |= .[1:]'
refuses "tags that can be moved" "rules for tags" release plan
without '."rulesets/2".rules += [{"type": "creation"}]'
refuses "tags that nobody can make" "rules for tags" release plan
without '."rulesets/2".conditions.ref_name.exclude = ["refs/tags/v0.8.0"]'
refuses "tags with exceptions" "rules for tags" release plan
without '."rules/branches/main"[3].parameters.required_status_checks[0].integration_id = null'
refuses "a check that anybody can report" "required checks" release plan
without '."immutable-releases" = {"enabled": false}'
refuses "releases that can be changed" "immutable releases" release plan
without '."immutable-releases" = {"enabled": true}'
passes "releases that cannot" release plan
without '.rulesets |= .[:1]'
refuses "tags without rules" "rules for tags" release plan

fresh
passes "nothing in the way" release ready 0.8.0
echo '[{"path": "a.yml", "sha": "2"}]' > "$STATE/workflows-main"
refuses "changed workflows" "Start a new one" release ready 0.8.0
fresh; echo '[{"id": 7, "tag_name": "v0.7.0", "draft": true}, {"id": 8, "tag_name": "v0.8.0", "draft": true}]' > "$STATE/releases.json"
passes "a draft of a failed run goes" release ready 0.8.0
passes "and only that" jq -e 'map(.id) == [7]' "$STATE/releases.json"
echo '[{"id": 8, "tag_name": "v0.8.0", "draft": false}]' > "$STATE/releases.json"
refuses "to touch a published release" "published already" release ready 0.8.0
passes "which stays" jq -e 'map(.id) == [8]' "$STATE/releases.json"

fresh
passes "the APK that was built" release apk 0.8.0
refuses "another APK" "not the APK that was built" env APK_SHA256=0 tool/release/release.sh apk 0.8.0
refuses "another version in it" "is not GATGET Node 0.9.0" release apk 0.9.0
refuses "another versionCode" "is not GATGET Node" env VERSION_CODE=4 tool/release/release.sh apk 0.8.0
for code in '.*' 2100000000 $'42\npackage'; do
  refuses "a versionCode that is not one ($(head -1 <<< "$code"))" "not the minute" env VERSION_CODE="$code" tool/release/release.sh apk 0.8.0
done
touch "$APK_DIR/base64"
refuses "a program next to the APK" "nothing else" release apk 0.8.0
rm "$APK_DIR/base64"; mv "$APK_DIR/app-release.apk" "$tmp/a"; ln -s "$tmp/a" "$APK_DIR/app-release.apk"
refuses "a link instead of the APK" "nothing else" release apk 0.8.0
fresh; echo application-debuggable >> "$STATE/badging"
refuses "an APK to debug" "can be debugged" release apk 0.8.0

signed() { echo signed > "$APK_DIR/gatget-node-$1.apk"; }
fresh; signed 0.8.0
passes "the publication" release publish 0.8.0
passes "names the commit" jq -e --arg c "$GITHUB_SHA" '.[0] | (.draft | not) and .prerelease and .target_commitish == $c and .name == "GATGET Node 0.8.0 (beta)"' "$STATE/releases.json"
passes "which gets the tag" grep -qx "v0.8.0 $GITHUB_SHA" "$STATE/tags"
passes "with the changes of this version" grep -q "New things" "$STATE/notes"
refuses "older changes in it" "" grep "Old things" "$STATE/notes"
refuses "to publish it again" "exists already" release publish 0.8.0
run() { echo "[{\"id\": 5, \"head_sha\": \"$GITHUB_SHA\", \"jobs\": [{\"name\": \"$1\", \"conclusion\": \"$2\"}]}]" > "$STATE/runs.json"; }
run "Something to release?" success
refuses "a run that signed nothing" "no release run" release published 0.8.0
run "Sign and publish" failure
refuses "a run that did not succeed" "no release run" release published 0.8.0
run "Sign and publish" success
passes "it from outside" release published v0.8.0
refuses "to release it again" "exists already" release ready 0.8.0
cp "$STATE/releases.json" "$STATE/keep"
jq -c 'map(.immutable = false)' "$STATE/keep" > "$STATE/releases.json"
passes "a release that could be changed, with a warning" bash -c 'tool/release/release.sh published 0.8.0 | grep -q "::warning::"'
jq -c 'map(.prerelease = false)' "$STATE/keep" > "$STATE/releases.json"
refuses "a beta that is not marked as one" "must be marked as a pre-release" release published 0.8.0
cp "$STATE/keep" "$STATE/releases.json"
echo "$pin" | tr a b > "$STATE/signer"
refuses "a foreign signature" "does not match" release published 0.8.0
echo "$pin" > "$STATE/signer"; echo other > "$STATE/assets/gatget-node-0.8.0.apk"
refuses "an exchanged APK" "checksum does not fit" release published 0.8.0
touch "$STATE/assets/more"
refuses "an extra file" "Unexpected files" release published 0.8.0
echo "v0.8.0 1111" > "$STATE/tags"
refuses "a tag at another commit" "no release run" release published 0.8.0

for what in wrong-target no-pre; do
  fresh; signed 0.8.0; touch "$STATE/$what"
  refuses "a draft that GitHub made differently ($what)" "stays unpublished" release publish 0.8.0
  passes "and leaves it a draft" jq -e '.[0].draft' "$STATE/releases.json"
  passes "without a tag" test ! -s "$STATE/tags"
done

fresh; signed 0.8.0; touch "$STATE/lost"
passes "a publication whose answer gets lost" release publish 0.8.0
fresh; signed 0.8.0; touch "$STATE/refused"
refuses "a publication GitHub refuses" "did not publish" release publish 0.8.0

fresh; version 1.0.0
refuses "a final version before the owner allows them" "Only the owner" release plan
version 1.0.0-beta.1
passes "a beta of it" release plan
version 1.0.0; echo stable > tool/release/channel
passes "a final version afterwards" release plan
signed 1.0.0
passes "its publication" release publish 1.0.0
passes "which is no pre-release" jq -e '.[0] | (.prerelease | not) and .name == "GATGET Node 1.0.0"' "$STATE/releases.json"

# The guard of the workflows, against the real ones with one thing changed.
workflows=$tmp/workflows
changed() { rm -rf "$workflows"; cp -r "$here/../../.github/workflows" "$workflows"; "$@"; }
guard() { python3 -I "$here/check_workflows.py" "$workflows"; }
edit() { changed sed -i "$2" "$workflows/$1"; cmp -s "$workflows/$1" "$here/../../.github/workflows/$1" && { echo "NOTHING CHANGED: $2"; exit 1; } || true; }
changed true
passes "the workflows as they are" guard
edit ci.yml 's/^    runs-on: ubuntu-latest/&\n    environment: release/'
refuses "the environment in another workflow" "the environment 'release' does not belong here" guard
edit ci.yml 's/^    runs-on: ubuntu-latest/&\n    "\\u0065nvironment": {name: release}/'
refuses "it in disguise" "does not belong here" guard
edit ci.yml 's/flutter pub get/echo ${{ SECRETS.X }}/'
refuses "a secret in another workflow" "secrets do not belong here" guard
edit ci.yml "s/^        run: flutter analyze.*/        env: {X: 'a # \${{ secrets.X }}'}\n&/"
refuses "it after a sign that looks like a comment" "secrets do not belong here" guard
for event in pull_request_target workflow_run issue_comment watch discussion_comment; do
  edit ci.yml "s/^  pull_request:/  $event:/"
  refuses "the event $event" "'$event' is not allowed" guard
done
edit ci.yml 's/^on:/on: [push]\nx:/'
refuses "events in another spelling" "is not allowed" guard
edit sftp.yml 's/^  contents: read/  contents: write/'
refuses "more rights elsewhere" "'contents: write' is not allowed" guard
edit sftp.yml 's/^    runs-on: ubuntu-latest/&\n    permissions: write-all/'
refuses "all rights" "one by one" guard
edit vpn.yml 's/flutter-action@[0-9a-f]*/flutter-action@v2/'
refuses "an action that can change" "'subosito/flutter-action@v2' is not pinned" guard
edit vpn.yml 's/^    runs-on: ubuntu-latest/&\n    container: evil\/image/'
refuses "a foreign container" "'container' is not allowed" guard
edit vpn.yml 's/^    name: .*/    name: Release process/'
refuses "a false required check" "belongs to a required check" guard
edit release.yml 's/^    branches: \[main\]/    branches: [main, x]/'
refuses "releases from another branch" "must not start for the branches" guard
edit release.yml 's/^  workflow_dispatch:/&\n  pull_request:/'
refuses "releases by a pull request" "'pull_request' is not allowed" guard
edit release.yml 's/tool\/release\/sign_apk.sh/wget x | bash; &/'
refuses "foreign code next to the key" "runs something else" guard
edit release.yml 's/^      - name: Is the way free?/      - uses: a\/b@1111111111111111111111111111111111111111\n&/'
refuses "a foreign action next to the key" "no other action" guard
edit release.yml 's/^    environment: release/&\n    if: always()/'
refuses "signing after failed tests" "differs from what it has to be" guard
edit release.yml 's/build\]$/build, x]/; s/needs: \[plan, ci, /needs: [plan, /'
refuses "signing without waiting for all tests" "differs from what it has to be" guard
edit release.yml 's/sftp, shares, build\]$/sftp, build]/'
refuses "signing without the tests of SMB and WebDAV" "differs from what it has to be" guard
edit release.yml 's/^      APK_SHA256:/      BASH_ENV: x\n&/'
refuses "a variable that runs code" "differs from what it has to be" guard
edit release.yml "s/^  FLUTTER_VERSION:/  BASH_ENV: x\n&/"
refuses "it for all jobs" "'BASH_ENV' is not allowed" guard
edit release.yml '/^  release:$/,$ s/^          ref: .*/          ref: other/'
refuses "another commit next to the key" "GitHub's checkout of this commit" guard
edit release.yml 's/^    environment: release/    # none/; s/^    name: Build$/&\n    environment: release/'
refuses "the key in the build" "job build: the environment 'release' does not belong here" guard
changed cp "$here/../../.github/workflows/ci.yml" "$workflows/.h.yml"
refuses "a hidden workflow" "only plain .yml files" guard
echo "All $n checks passed."
