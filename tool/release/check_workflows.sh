#!/usr/bin/env bash
# Guards the way to the release key (ADR 0033). Runs with every push.
#
#   tool/release/check_workflows.sh [directory]
set -euo pipefail

dir=${1:-"$(cd "$(dirname "$0")/../.." && pwd)/.github/workflows"}
cd "$dir"
bad=0
complain() { echo "::error::$1"; bad=1; }
# Without comments: they may talk about all of this.
code() { sed 's/^[[:space:]]*#.*//; s/[[:space:]]#.*//' "$1"; }

for file in *; do
  case "$file" in *.yml) ;; *) complain "$file: only .yml files belong here."; continue ;; esac
  text=$(code "$file")
  has() { grep -qE -- "$1" <<< "$text"; }

  if [ "$file" != release.yml ]; then
    ! has 'secrets' || complain "$file: only release.yml may use secrets."
    ! has '\bwrite(-all)?\b|read-all' || complain "$file: only release.yml may get more than reading rights."
    ! has '^[[:space:]]*("|'"'"')?environment' || [ "$file" = release-process.yml ] || complain "$file: only release.yml may use an environment."
  fi
  # They run with the rights of main for events from outside.
  ! has '\b(pull_request_target|workflow_run|issue_comment|issues|repository_dispatch|discussion)\b' ||
    complain "$file: events that people from outside can cause must not run with the rights of main."
  grep -qx 'permissions:' <<< "$text" && [ "$(grep -A1 -x 'permissions:' <<< "$text" | tail -1)" = '  contents: read' ] ||
    complain "$file: must begin with the permissions 'contents: read'."
  while read -r action; do
    [[ $action =~ ^\./\.github/workflows/[a-z-]+\.yml$ || $action =~ ^[A-Za-z0-9_./-]+@[0-9a-f]{40}$ ]] ||
      complain "$file: '$action' is not pinned to a commit."
  done < <(sed -nE "s/^[[:space:]]*(- )?[\"']?uses[\"']?[[:space:]]*:[[:space:]]*//p" <<< "$text" | tr -d "\"' ")
done

release=$(code release.yml)
count() { grep -cE -- "$1" <<< "$release" || true; }
[ "$(sed -n '/^on:/,/^[a-z]*:/p' <<< "$release" | grep -oE '^  [a-z_]+' | tr -d ' ' | sort | paste -sd,)" = push,workflow_dispatch ] &&
  grep -qx '    branches: \[main\]' <<< "$release" ||
  complain "release.yml: may only start by a push to main or by hand."
[ "$(count 'environment: *release$')" = 1 ] && [ "$(count 'environment')" = 1 ] || complain "release.yml: exactly one job uses the environment release."
[ "$(count 'write')" = 1 ] && [ "$(count '^      contents: write$')" = 1 ] || complain "release.yml: exactly one job may write contents, and nothing else."
[ "$(count 'secrets')" = 4 ] || complain "release.yml: the four secrets belong to exactly one step."
# In the job with the key, no code but ours and GitHub's checkout.
job=$(sed -n '/^  release:$/,/^  [a-z]*:$/p' <<< "$release")
[ "$(grep -E 'uses:' <<< "$job" | grep -cvE 'actions/checkout@')" = 0 ] && ! grep -qE 'flutter|gradle|npm|pip|curl|cache' <<< "$job" ||
  complain "release.yml: the job with the key must not run foreign code."
[ "$bad" = 0 ] || exit 1
echo "The workflows keep to the rules."
