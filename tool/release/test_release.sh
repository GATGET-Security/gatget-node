#!/usr/bin/env bash
# Tests release.sh in a throw-away repository, against an imitation of `gh`
# that keeps its state in files. Needs git and jq, no network.
set -euo pipefail

here=$(cd "$(dirname "$0")" && pwd)
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
export STATE=$tmp/state GITHUB_REPOSITORY=example/app GITHUB_REF=refs/heads/main DEFAULT_BRANCH=main
export RETRY_SECONDS=0 GITHUB_STEP_SUMMARY=$tmp/summary VERSION_CODE=42 PATH="$tmp/bin:$PATH"

mkdir -p "$tmp/bin" "$tmp/repo/android" "$tmp/repo/build/app/outputs/flutter-apk"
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
    '. + [{tag_name: $t, target_commitish: $c, name: $n, draft: $d, prerelease: $p, assets: $a}]' "$STATE/releases.json" > "$STATE/r" && mv "$STATE/r" "$STATE/releases.json"
  exit
fi
if [ "$1 $2" = "release download" ]; then cp "$STATE"/assets/* "$7/"; exit; fi
[ "$1" = api ] && [ "$3" = --jq ] || { echo "unknown: $*" >&2; exit 1; }
path=${2#repos/example/app/}
case "$path" in
  git/matching-refs/tags/*) # Like GitHub: everything that starts so.
    json=$(jq -Rn --arg p "${path#git/matching-refs/tags/}" '[inputs | split(" ") | select(.[0] | startswith($p)) | {ref: ("refs/tags/" + .[0])}]' < "$STATE/tags") ;;
  releases\?*) json=$(cat "$STATE/releases.json") ;;
  releases/tags/*) json=$(jq -e --arg t "${path#releases/tags/}" 'map(select(.tag_name == $t and .draft == false)) | .[0] // empty' "$STATE/releases.json") ;;
  contents/.github/workflows\?ref=*) json=$(cat "$STATE/workflows-${path#*=}") ;;
  commits/*) sha=$(awk -v t="${path#commits/}" '$1 == t { print $2 }' "$STATE/tags"); [ -n "$sha" ]; json="{\"sha\": \"$sha\"}" ;;
  actions/workflows/release.yml/runs\?*) json="{\"total_count\": $(grep -c "${path##*head_sha=}" "$STATE/runs" || true)}" ;;
  *) echo "unknown: $path" >&2; exit 1 ;;
esac
jq -r "$4" <<< "$json"
GH
cat > "$tmp/bin/apksigner" <<'SIGNER'
#!/usr/bin/env bash
echo "Signer #1 certificate SHA-256 digest: $(cat "$STATE/signer")"
SIGNER
chmod +x "$tmp/bin/"*
export APKSIGNER=$tmp/bin/apksigner

cd "$tmp/repo"
mkdir -p tool/release && cp "$here/release.sh" "$here/verify_apk_cert.sh" tool/release/
printf 'name: app\nversion: 0.8.0+1\n' > pubspec.yaml
printf '# Changelog\n\n## [0.8.0] – today\n\nNew things.\n\n## [0.7.0]\n\nOld things.\n' > CHANGELOG.md
pin=$(printf 'a%.0s' $(seq 64)); echo "$pin" > android/release-cert.sha256
echo apk > build/app/outputs/flutter-apk/app-release.apk
git init -q -b main . && git add . && git -c user.name=t -c user.email=t@example.invalid commit -qm "The commit"
GITHUB_SHA=$(git rev-parse HEAD); export GITHUB_SHA

fresh() {
  rm -rf "$STATE"; mkdir -p "$STATE/assets"
  echo '[]' > "$STATE/releases.json"; : > "$STATE/tags"; : > "$STATE/runs"; echo "$pin" > "$STATE/signer"
  echo '[{"path": "a.yml", "sha": "1"}]' | tee "$STATE/workflows-main" > "$STATE/workflows-$GITHUB_SHA"
  : > "$GITHUB_STEP_SUMMARY"
  rm -f gatget-node-*
}
n=0
passes() { n=$((n + 1)); if ! out=$("${@:2}" 2>&1); then echo "FAILED: $1"; echo "$out"; exit 1; fi; echo "ok  $1"; }
refuses() { # <what> <part of the message> <command…>
  n=$((n + 1))
  if out=$("${@:3}" 2>&1); then echo "NOT REFUSED: $1"; echo "$out"; exit 1; fi
  grep -qF "$2" <<< "$out" || { echo "OTHER REASON: $1"; echo "$out"; exit 1; }
  echo "ok  refuses $1"
}
release() { tool/release/release.sh "$@"; }
publish() { jq -c 'map(.draft = false)' "$STATE/releases.json" > "$STATE/r" && mv "$STATE/r" "$STATE/releases.json"; echo "v0.8.0 $1" >> "$STATE/tags"; }

fresh
passes "a good version" release check 0.8.0
passes "also written with v" release check v0.8.0
refuses "another version" "main has version 0.8.0" release check 0.9.0
refuses "no version" "must look like" release check '0.8.0; ls'
refuses "a second line" "must look like" release check $'0.8.0\nx'
refuses "another branch" "Start this workflow from the branch main" env GITHUB_REF=refs/heads/other tool/release/release.sh check 0.8.0
refuses "another commit" "not the commit" env GITHUB_SHA=0000 tool/release/release.sh check 0.8.0
echo "v0.8.0-beta.1 $GITHUB_SHA" > "$STATE/tags"
passes "the tag of a beta does not matter" release check 0.8.0
echo "v0.8.0 $GITHUB_SHA" > "$STATE/tags"
refuses "an existing tag" "exists already" release check 0.8.0
refuses "an existing tag before signing" "exists already" release ready 0.8.0
fresh; touch "$STATE/down"
refuses "when GitHub does not answer" "HTTP 502" release check 0.8.0
refuses "when GitHub does not answer, before signing" "HTTP 502" release ready 0.8.0

fresh
passes "nothing in the way" release ready 0.8.0
echo '[{"path": "a.yml", "sha": "2"}]' > "$STATE/workflows-main"
refuses "changed workflows" "Start a new one" release ready 0.8.0

fresh
passes "the draft" release draft 0.8.0
passes "names the commit" jq -e --arg c "$GITHUB_SHA" '.[0] | .draft and .prerelease and .target_commitish == $c and .name == "GATGET Node 0.8.0 (beta)"' "$STATE/releases.json"
passes "and makes no tag" test ! -s "$STATE/tags"
passes "with the changes of this version" grep -q "New things" "$STATE/notes"
refuses "older changes in it" "" grep "Old things" "$STATE/notes"
refuses "a second draft" "There is a draft" release ready 0.8.0
refuses "an unpublished release as published" "" release published 0.8.0

publish "$GITHUB_SHA"; echo "$GITHUB_SHA" > "$STATE/runs"
passes "the published release" release published v0.8.0
refuses "to release it again" "exists already" release ready 0.8.0
cp "$STATE/releases.json" "$STATE/keep"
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
refuses "a tag at another commit" "no successful release run" release published 0.8.0

fresh; touch "$STATE/wrong-target"
refuses "a draft that GitHub made differently" "Do not publish it" release draft 0.8.0
fresh; touch "$STATE/no-pre"
refuses "a draft that is not marked as a beta" "Do not publish it" release draft 0.8.0

fresh
sed -i 's/0\.8\.0+1/1.0.0+2/' pubspec.yaml; sed -i 's/\[0\.8\.0\]/[1.0.0]/' CHANGELOG.md
passes "the draft of a final version" release draft 1.0.0
passes "which is no pre-release" jq -e '.[0] | .draft and (.prerelease | not) and .name == "GATGET Node 1.0.0"' "$STATE/releases.json"
echo "All $n checks passed."
