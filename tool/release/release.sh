#!/usr/bin/env bash
# What release.yml and release-check.yml ask of GitHub (docs/release.md,
# ADR 0033). No tag is made here: the draft names the commit, and GitHub
# makes the tag there when the draft is published.
#
#   release.sh plan                 # first job: anything to release? No secrets, no write access
#   release.sh ready <version>      # before the key is used
#   release.sh apk <version>        # is $APK_DIR/app-release.apk the one that was built?
#   release.sh publish <version>    # draft with the signed APK, look at it, publish
#   release.sh published <version>  # afterwards: tag, files and signature
#
# The commit is GITHUB_SHA, fixed by GitHub when the run starts. Every
# question GitHub does not answer ends the script.
set -euo pipefail

command=${1:?command}
api="repos/${GITHUB_REPOSITORY:?}"
main=${DEFAULT_BRANCH:-main}
summary=${GITHUB_STEP_SUMMARY:-/dev/null}
fail() { echo "::error::$1"; exit 1; }

if [ "$command" = plan ]; then
  version=$(sed -n 's/^version: *\([^+]*\).*/\1/p' pubspec.yaml)
else
  version=${2:?version}
  version=${version#v}
fi
[[ $version =~ ^[0-9]+\.[0-9]+\.[0-9]+(-[0-9A-Za-z.]+)?$ ]] ||
  fail "The version must look like 1.2.3 or 1.2.3-beta.1."
tag="v$version"
name="gatget-node-$version"

tags() { gh api --paginate "$api/git/matching-refs/tags/v" --jq '.[].ref | ltrimstr("refs/tags/")'; }
no_tag() {
  local all
  all=$(tags)
  if grep -qxF "$tag" <<< "$all"; then
    fail "The tag $tag exists already. Its commit would count, not the checked one. Raise the version."
  fi
}

# Only an answer from GitHub can say so, also when a former run is repeated.
newest() {
  local all top
  all=$(tags)
  # A label comes before the version it leads to: ~ sorts before everything.
  top=$({ grep -E '^v[0-9]+\.[0-9]+\.[0-9]+(-[0-9A-Za-z.]+)?$' <<< "$all" || true; echo "$tag"; } | sed 's/-/~/' | sort -V | tail -1 | sed 's/~/-/')
  [ "$top" = "$tag" ] || fail "$version is older than $top, which has a tag already."
}

# Published ones and drafts; drafts only with write access.
releases() { gh api "$api/releases?per_page=100" --jq ".[] | select(.tag_name == \"$tag\") | $1"; }

# Versions 0.x and those with a label (1.0.0-beta.1) are betas: pre-releases on
# GitHub. The update check of the app offers them to users of a beta (ADR 0030).
case "$version" in 0.* | *-*) beta=true ;; *) beta=false ;; esac

changes() { awk -v v="## [$version]" 'index($0, "## [") == 1 { on = index($0, v) == 1; next } on' CHANGELOG.md; }

at_commit() { [ "$(git rev-parse HEAD)" = "${GITHUB_SHA:?}" ] || fail "This is not the commit the run was started for."; }

# What the code cannot enforce itself. Without it nothing is signed.
settings() {
  local missing='' found env rules id
  want() { [ "$2" = "$3" ] || missing+=$'\n'"- $1 (found: ${2:-nothing})"; }
  env=$(gh api "$api/environments/release" --jq '.deployment_branch_policy.custom_branch_policies')
  want "environment release: selected branches only" "$env" true
  if [ "$env" = true ]; then
    found=$(gh api "$api/environments/release/deployment-branch-policies" --jq '[.branch_policies[] | "\(.type) \(.name)"] | sort | join(",")')
    want "environment release: only the branch $main, no tags" "$found" "branch $main"
  fi
  found=$(gh api "$api/environments/release-process" --jq '[.protection_rules[] | select(.type == "required_reviewers") | .reviewers[]] | length > 0') || found=missing
  want "environment release-process: needs the owner" "$found" true
  rules=$(gh api "$api/rules/branches/$main" --jq '.[].type' | sort | paste -sd' ')
  want "rules for $main" "$rules" "deletion non_fast_forward pull_request required_status_checks"
  found=$(gh api "$api/rules/branches/$main" --jq '[.[] | select(.type == "required_status_checks") | .parameters.required_status_checks[] | "\(.context) by \(.integration_id)"] | sort | join(", ")')
  # 15368 is GitHub Actions.
  want "required checks of $main" "$found" "Format · Analyze · Test by 15368, Release process by 15368"
  found=
  for id in $(gh api "$api/rulesets" --jq '.[] | select(.target == "tag" and .enforcement == "active") | .id'); do
    found+=$(gh api "$api/rulesets/$id" --jq '"\(.conditions.ref_name | (.include + (.exclude | map("not " + .))) | join(",")): \([.rules[].type] | sort | join(" "))"')
  done
  want "rules for tags" "$found" "refs/tags/v*: deletion update"
  # A run may not be allowed to ask this; "published" looks at the result.
  found=$(gh api "$api/immutable-releases" --jq .enabled 2>/dev/null) || found=unknown
  [ "$found" != false ] || missing+=$'\n'"- immutable releases (found: off)"
  [ -z "$missing" ] || fail "The repository is not protected as it has to be. Run tool/release/protect_repository.sh or see docs/release.md:${missing//$'\n'/%0A}"
}

case "$command" in
  plan)
    [ "${GITHUB_REF:?}" = "refs/heads/$main" ] || fail "Start this workflow from the branch $main, not from $GITHUB_REF."
    at_commit
    all=$(tags)
    if grep -qxF "$tag" <<< "$all"; then
      [ "$(gh api "$api/releases/tags/$tag" --jq .draft)" = false ] || fail "The tag $tag exists without a release. Raise the version."
      echo "$version is released. A new release needs a higher version in pubspec.yaml." | tee -a "$summary"
      exit
    fi
    newest
    [ -n "$(changes | tr -d '[:space:]')" ] || fail "CHANGELOG.md has no section [$version]."
    [ -s android/release-cert.sha256 ] || fail "android/release-cert.sha256 is missing. Create the release key first (docs/release.md)."
    $beta || [ "$(cat tool/release/channel)" = stable ] ||
      fail "$version would be a final version. Only the owner can allow them (tool/release/channel, docs/release.md)."
    settings
    echo "version=$version" >> "${GITHUB_OUTPUT:-/dev/stdout}"
    {
      echo "## Release $version"
      echo "Commit \`$GITHUB_SHA\`: $(git log -1 --format=%s)"
      echo
      echo "If all tests pass, exactly this commit is built, signed and published."
    } >> "$summary"
    ;;

  ready)
    at_commit
    settings
    no_tag
    newest
    # A draft is what a failed run has left behind. Nobody has seen it.
    found=$(releases '"\(.draft) \(.id)"')
    while read -r draft id; do
      [ -n "$draft" ] || continue
      [ "$draft" = true ] || fail "$version is published already."
      gh api -X DELETE "$api/releases/$id"
      echo "Deleted the draft $id of a former run."
    done <<< "$found"
    # GitHub refuses a workflow's token a release for a commit whose workflows
    # differ from those of the default branch. Better to know before signing.
    here=$(gh api "$api/contents/.github/workflows?ref=$GITHUB_SHA" --jq '.[] | "\(.path) \(.sha)"')
    now=$(gh api "$api/contents/.github/workflows?ref=$main" --jq '.[] | "\(.path) \(.sha)"')
    [ -n "$here" ] && [ "$here" = "$now" ] || fail "The workflows on $main have changed since this run was started. Start a new one."
    echo "Nothing stands in the way of $tag at $GITHUB_SHA."
    ;;

  apk)
    dir=${APK_DIR:?}
    [ "$(ls -A "$dir")" = app-release.apk ] && [ -f "$dir/app-release.apk" ] && [ ! -L "$dir/app-release.apk" ] ||
      fail "The build must leave one APK and nothing else: $(ls -A "$dir" | paste -sd' ')"
    [ "$(sha256sum "$dir/app-release.apk" | cut -d' ' -f1)" = "${APK_SHA256:?}" ] || fail "This is not the APK that was built."
    # The build made up this number; too high a one would end all updates.
    [[ ${VERSION_CODE:?} =~ ^[0-9]{1,10}$ ]] && [ "$VERSION_CODE" -le $((($(date -u +%s) - 1767225600) / 60)) ] ||
      fail "The versionCode is not the minute of the build."
    aapt=${AAPT2:-$(ls -d "$ANDROID_HOME"/build-tools/*/ | sort -V | tail -1)aapt2}
    badging=$("$aapt" dump badging "$dir/app-release.apk")
    grep -q "^package: name='dev.gatget.node' versionCode='$VERSION_CODE' versionName='$version'" <<< "$badging" ||
      fail "The APK is not GATGET Node $version ($VERSION_CODE): $(head -1 <<< "$badging")"
    ! grep -q '^application-debuggable' <<< "$badging" || fail "The APK can be debugged."
    echo "The APK is GATGET Node $version ($VERSION_CODE)."
    ;;

  publish)
    at_commit
    notes=$(mktemp)
    changed=$(changes)
    cert=$(tr -d '\r\n' < android/release-cert.sha256)
    cd "${APK_DIR:?}"
    sha256sum "$name.apk" > "$name.apk.sha256"
    sum=$(cut -d' ' -f1 "$name.apk.sha256")
    {
      echo "**Download:** \`$name.apk\` · checksum in \`$name.apk.sha256\`"
      echo
      echo "- SHA-256 (APK): \`$sum\`"
      echo "- Signing certificate SHA-256: \`$cert\`"
      echo "- versionCode: ${VERSION_CODE:?}"
      echo "- Commit: $GITHUB_SHA"
      echo
      echo "Verify: \`sha256sum -c $name.apk.sha256\`"
      echo
      echo "$changed"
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
    files="$name.apk=sha256:$sum $name.apk.sha256=sha256:$(sha256sum "$name.apk.sha256" | cut -d' ' -f1)"
    for _ in $(seq 10); do
      actual=$(releases '"\(.draft) \(.prerelease) \(.target_commitish) \([.assets | sort_by(.name)[] | "\(.name)=\(.digest)"] | join(" "))"')
      [ "$actual" = "true $beta $GITHUB_SHA $files" ] && break
      sleep "${RETRY_SECONDS:-3}"
    done
    [ "$actual" = "true $beta $GITHUB_SHA $files" ] || fail "The draft is not as intended and stays unpublished. Found: ${actual:-nothing}"
    no_tag
    id=$(releases .id)
    [[ $id =~ ^[0-9]+$ ]] || fail "There is more than one draft for $tag."
    # The answer may get lost although it worked.
    gh api -X PATCH "$api/releases/$id" -F draft=false --jq .html_url || true
    for _ in $(seq 10); do
      state=$(gh api "$api/releases/tags/$tag" --jq '"\(.draft) \(.id)"') && [ "$state" = "false $id" ] && break
      sleep "${RETRY_SECONDS:-3}"
    done
    [ "$state" = "false $id" ] || fail "GitHub did not publish the draft. Run the failed job again."
    echo "Published: $tag at \`$GITHUB_SHA\`" | tee -a "$summary"
    echo "SHA-256 (APK): \`$sum\`, versionCode $VERSION_CODE" >> "$summary"
    ;;

  published)
    for _ in $(seq 10); do
      commit=$(gh api "$api/commits/$tag" --jq .sha) && break
      sleep "${RETRY_SECONDS:-3}"
    done
    [ -n "$commit" ] || fail "There is no tag $tag."
    [ "$(gh api "$api/releases/tags/$tag" --jq .draft)" = false ] || fail "$tag is not published."
    [ "$(gh api "$api/releases/tags/$tag" --jq .prerelease)" = "$beta" ] ||
      fail "$tag must$($beta || echo ' not') be marked as a pre-release. Edit the release and change that box."
    # A run counts if it has signed something: this one, or a former one. The
    # job had another name before 0.9.1.
    signed=0
    for run in $(gh api "$api/actions/workflows/release.yml/runs?branch=$main&head_sha=$commit" --jq '.workflow_runs[].id'); do
      signed=$((signed + $(gh api "$api/actions/runs/$run/jobs?per_page=100&filter=all" \
        --jq '[.jobs[] | select((.name == "Sign and publish" or .name == "Build, sign, draft") and .conclusion == "success")] | length')))
    done
    [ "$signed" -gt 0 ] || fail "$tag points to $commit, and no release run on $main has signed it. Do not install it, and release a new version."
    dir=$(mktemp -d)
    gh release download "$tag" --repo "$GITHUB_REPOSITORY" --dir "$dir"
    [ "$(ls "$dir")" = "$(printf '%s\n' "$name.apk" "$name.apk.sha256")" ] || fail "Unexpected files in the release: $(ls "$dir" | paste -sd' ')"
    (cd "$dir" && sha256sum -c "$name.apk.sha256") || fail "The checksum does not fit the APK. Do not install it, and release a new version."
    "$(dirname "$0")/verify_apk_cert.sh" "$dir/$name.apk" android/release-cert.sha256
    [ "$(gh api "$api/releases/tags/$tag" --jq .immutable)" = true ] ||
      echo "::warning::GitHub would still let somebody exchange the files of $tag. Turn on immutable releases (docs/release.md)."
    echo "$tag is at the checked commit \`$commit\`; files and signature are right." | tee -a "$summary"
    ;;

  *) fail "Unknown command: $command" ;;
esac
