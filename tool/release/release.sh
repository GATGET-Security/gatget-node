#!/usr/bin/env bash
# What release.yml and release-check.yml ask of GitHub (docs/release.md,
# ADR 0027). No tag is made here: the draft names the commit, and GitHub
# makes the tag there when the owner publishes.
#
#   release.sh check <version>      # first job: no secrets, no write access
#   release.sh ready <version>      # after the approval, before the key is used
#   release.sh draft <version>      # the draft with the signed APK
#   release.sh published <version>  # afterwards: tag, files and signature
#
# The commit is GITHUB_SHA, fixed by GitHub when the run starts. Every
# question GitHub does not answer ends the script.
set -euo pipefail

command=${1:?command}
version=${2:?version}
version=${version#v}
api="repos/${GITHUB_REPOSITORY:?}"
tag="v$version"
main=${DEFAULT_BRANCH:-main}
name="gatget-node-$version"
summary=${GITHUB_STEP_SUMMARY:-/dev/null}
fail() { echo "::error::$1"; exit 1; }

[[ $version =~ ^[0-9]+\.[0-9]+\.[0-9]+(-[0-9A-Za-z.]+)?$ ]] ||
  fail "The version must look like 1.2.3 or 1.2.3-beta.1."

no_tag() {
  local refs
  refs=$(gh api "$api/git/matching-refs/tags/$tag" --jq '.[].ref')
  if grep -qxF "refs/tags/$tag" <<< "$refs"; then
    fail "The tag $tag exists already. Its commit would count, not the checked one. Raise the version, or delete the tag if it was a mistake."
  fi
}

# Published ones and drafts; drafts only with write access.
releases() { gh api "$api/releases?per_page=100" --jq ".[] | select(.tag_name == \"$tag\") | $1"; }

# Versions 0.x and those with a label (1.0.0-beta.1) are betas: pre-releases on
# GitHub. The update check of the app offers them to users of a beta (ADR 0030).
case "$version" in 0.* | *-*) beta=true ;; *) beta=false ;; esac

changes() { awk -v v="## [$version]" 'index($0, "## [") == 1 { on = index($0, v) == 1; next } on' CHANGELOG.md; }

case "$command" in
  check)
    [ "${GITHUB_REF:?}" = "refs/heads/$main" ] || fail "Start this workflow from the branch $main, not from $GITHUB_REF."
    [ "$(git rev-parse HEAD)" = "${GITHUB_SHA:?}" ] || fail "This is not the commit the run was started for."
    have=$(sed -n 's/^version: *\([^+]*\).*/\1/p' pubspec.yaml)
    [ "$have" = "$version" ] || fail "You entered $version, but $main has version $have."
    [ -n "$(changes | tr -d '[:space:]')" ] || fail "CHANGELOG.md has no section [$version]."
    [ -s android/release-cert.sha256 ] || fail "android/release-cert.sha256 is missing. Create the release key first (docs/release.md)."
    no_tag
    {
      echo "## Release $version"
      echo "Commit \`$GITHUB_SHA\`: $(git log -1 --format=%s)"
      echo
      echo "If the checks pass, the run waits for your approval. Then exactly this commit is built and signed."
    } >> "$summary"
    ;;

  ready)
    no_tag
    found=$(releases 'if .draft then "draft" else "published" end')
    case "$found" in
      '') ;;
      *published*) fail "$version is published already." ;;
      *) fail "There is a draft for $tag already. Delete it on the page Releases, then start again." ;;
    esac
    # GitHub refuses a workflow's token a release for a commit whose workflows
    # differ from those of the default branch. Better to know before signing.
    here=$(gh api "$api/contents/.github/workflows?ref=${GITHUB_SHA:?}" --jq '.[] | "\(.path) \(.sha)"')
    now=$(gh api "$api/contents/.github/workflows?ref=$main" --jq '.[] | "\(.path) \(.sha)"')
    [ -n "$here" ] && [ "$here" = "$now" ] || fail "The workflows on $main have changed since this run was started. Start a new one."
    echo "Nothing stands in the way of $tag at $GITHUB_SHA."
    ;;

  draft)
    [ "$(git rev-parse HEAD)" = "${GITHUB_SHA:?}" ] || fail "This is not the commit the run was started for."
    cp build/app/outputs/flutter-apk/app-release.apk "$name.apk"
    sha256sum "$name.apk" > "$name.apk.sha256"
    sum=$(cut -d' ' -f1 "$name.apk.sha256")
    notes=$(mktemp)
    {
      echo "**Download:** \`$name.apk\` · checksum in \`$name.apk.sha256\`"
      echo
      echo "- SHA-256 (APK): \`$sum\`"
      echo "- Signing certificate SHA-256: \`$(tr -d '\r\n' < android/release-cert.sha256)\`"
      echo "- versionCode: ${VERSION_CODE:?}"
      echo "- Commit: $GITHUB_SHA"
      echo
      echo "Verify: \`sha256sum -c $name.apk.sha256\`"
      echo
      changes
    } > "$notes"
    options=(--repo "$GITHUB_REPOSITORY" --draft --target "$GITHUB_SHA" --notes-file "$notes")
    title="GATGET Node $version"
    if $beta; then
      title+=" (beta)"
      options+=(--prerelease)
    fi
    no_tag
    gh release create "$tag" "$name.apk" "$name.apk.sha256" --title "$title" "${options[@]}"

    # What did GitHub make of it? The list may lag behind a little.
    expected="true $beta $GITHUB_SHA $name.apk=sha256:$sum $name.apk.sha256=sha256:$(sha256sum "$name.apk.sha256" | cut -d' ' -f1)"
    for _ in $(seq 10); do
      actual=$(releases '"\(.draft) \(.prerelease) \(.target_commitish) \([.assets | sort_by(.name)[] | "\(.name)=\(.digest)"] | join(" "))"')
      [ "$actual" = "$expected" ] && break
      sleep "${RETRY_SECONDS:-3}"
    done
    [ "$actual" = "$expected" ] || fail "The draft is not as intended. Do not publish it, delete it. Found: ${actual:-nothing}"
    no_tag
    {
      echo "## The draft for $version is ready"
      echo "- Tag \`$tag\` will be made at \`$GITHUB_SHA\` when you publish. It does not exist yet."
      echo "- SHA-256 (APK): \`$sum\`, versionCode $VERSION_CODE"
      echo
      echo "[Releases](${GITHUB_SERVER_URL:-https://github.com}/$GITHUB_REPOSITORY/releases) → pencil → look at it, leave tag, target and the box \"pre-release\" as they are → **Publish release**."
    } >> "$summary"
    ;;

  published)
    commit=$(gh api "$api/commits/$tag" --jq .sha)
    [ "$(gh api "$api/releases/tags/$tag" --jq .draft)" = false ] || fail "$tag is not published."
    [ "$(gh api "$api/releases/tags/$tag" --jq .prerelease)" = "$beta" ] ||
      fail "$tag must$($beta || echo ' not') be marked as a pre-release. Edit the release and change that box."
    runs=$(gh api "$api/actions/workflows/release.yml/runs?branch=$main&event=workflow_dispatch&status=success&head_sha=$commit" --jq .total_count)
    [ "$runs" -gt 0 ] || fail "$tag points to $commit, and no successful release run on $main belongs to it. Withdraw the release."
    dir=$(mktemp -d)
    gh release download "$tag" --repo "$GITHUB_REPOSITORY" --dir "$dir"
    [ "$(ls "$dir")" = "$(printf '%s\n' "$name.apk" "$name.apk.sha256")" ] || fail "Unexpected files in the release: $(ls "$dir" | paste -sd' ')"
    (cd "$dir" && sha256sum -c "$name.apk.sha256") || fail "The checksum does not fit the APK. Withdraw the release."
    "$(dirname "$0")/verify_apk_cert.sh" "$dir/$name.apk" android/release-cert.sha256
    echo "$tag is at the checked commit \`$commit\`; files and signature are right." | tee -a "$summary"
    ;;

  *) fail "Unknown command: $command" ;;
esac
