#!/usr/bin/env bash
# Sets the protections the automatic releases rely on (docs/release.md,
# ADR 0033) and shows the result. Only the owner runs this. Needs the
# GitHub CLI (gh), logged in with admin rights. Run it from a clone.
#
#   tool/release/protect_repository.sh           # set, then check
#   tool/release/protect_repository.sh --check   # only check
#
# - Refuses to run while the repository is private, or while a cache of the
#   old test signing key is left.
# - Can be run again: what exists is brought to the same state.
# - Touches no secrets and no code, and does not change the visibility.
set -euo pipefail

repo=GATGET-Security/gatget-node
api="repos/$repo"
case "${1:-}" in
  -h|--help) sed -n '2,13p' "$0"; exit 0 ;;
  ''|--check) ;;
  *) echo "Unknown option: $1" >&2; exit 1 ;;
esac
cd "$(dirname "$0")/../.."

command -v gh >/dev/null || { echo "gh (GitHub CLI) not found: https://cli.github.com" >&2; exit 1; }
gh auth status >/dev/null 2>&1 || { echo "gh is not logged in. Run: gh auth login" >&2; exit 1; }
[ "$(gh api "$api" --jq .permissions.admin)" = true ] || { echo "Admin rights on $repo are needed." >&2; exit 1; }
[ "$(gh api "$api" --jq .visibility)" = public ] || { echo "$repo is not public yet. GitHub Free offers these protections only then." >&2; exit 1; }
if [ "$(gh api "$api/actions/caches?key=android-debug-keystore" --jq .total_count)" != 0 ]; then
  echo "The old test signing key is still in the Actions caches, where anybody can now read it." >&2
  echo "Delete it at once: gh cache delete --all --repo $repo" >&2
  exit 1
fi

ruleset_id() { gh api "$api/rulesets" --jq ".[] | select(.name == \"$1\") | .id"; }

if [ "${1:-}" != --check ]; then
  echo "Environment 'release': only runs of main get the key"
  # First the branches, then the approval: at no time is there neither.
  current=$(gh api "$api/environments/release" --jq '[.protection_rules[]? | select(.type == "required_reviewers") | .reviewers[] | {type, id: .reviewer.id}]' 2>/dev/null) || current='[]'
  environment() { # <name> <reviewers> <branch policy>
    gh api -X PUT "$api/environments/$1" --input - >/dev/null <<< "{\"reviewers\": $2, \"deployment_branch_policy\": $3}"
  }
  selected='{"protected_branches": false, "custom_branch_policies": true}'
  environment release "$current" "$selected"
  policies="$api/environments/release/deployment-branch-policies"
  gh api "$policies" --jq '.branch_policies[] | "\(.id) \(.type) \(.name)"' | while read -r id policy; do
    [ "$policy" = 'branch main' ] || gh api -X DELETE "$policies/$id" >/dev/null
  done
  gh api "$policies" --jq '.branch_policies[] | "\(.type) \(.name)"' | grep -qxF 'branch main' ||
    gh api -X POST "$policies" -f type=branch -f name=main >/dev/null
  environment release '[]' "$selected"

  echo "Environment 'release-process': your approval for changes of the release process"
  me=$(gh api user --jq .id)
  environment release-process "[{\"type\": \"User\", \"id\": $me}]" null

  echo "Releases: nobody changes the files or the tag of a published one"
  gh api -X PUT "$api/immutable-releases" >/dev/null

  echo "Actions: read-only token, approval for everybody from outside"
  gh api -X PUT "$api/actions/permissions/workflow" -f default_workflow_permissions=read -F can_approve_pull_request_reviews=false >/dev/null
  gh api -X PUT "$api/actions/permissions/fork-pr-contributor-approval" -f approval_policy=all_external_contributors >/dev/null

  echo "Security: private reports, secret scanning, Dependabot alerts"
  gh api -X PUT "$api/private-vulnerability-reporting" >/dev/null
  gh api -X PUT "$api/vulnerability-alerts" >/dev/null
  gh api -X PATCH "$api" --input - >/dev/null <<'JSON'
{"security_and_analysis": {"secret_scanning": {"status": "enabled"}, "secret_scanning_push_protection": {"status": "enabled"}}}
JSON

  echo "Rules for main and for release tags"
  for file in main release-tags; do
    name=$(sed -n 's/^  "name": "\(.*\)",$/\1/p' ".github/rulesets/$file.json")
    id=$(ruleset_id "$name")
    if [ -n "$id" ]; then
      gh api -X PUT "$api/rulesets/$id" --input ".github/rulesets/$file.json" >/dev/null
    else
      gh api -X POST "$api/rulesets" --input ".github/rulesets/$file.json" >/dev/null
    fi
  done
  echo
fi

bad=0
check() { # <what> <expected> <gh api arguments…>
  local what=$1 expected=$2 actual
  shift 2
  actual=$(gh api "$@" 2>/dev/null | sort | paste -sd, -) || actual=missing
  if [ "$actual" = "$expected" ]; then echo "  ok       $what"; else echo "  MISSING  $what (found: ${actual:-nothing})"; bad=1; fi
}
echo "State of $repo:"
check "release: only main, no tags" 'branch main' "$api/environments/release/deployment-branch-policies" --jq '.branch_policies[] | "\(.type) \(.name)"'
check "release: runs without an approval" 0 "$api/environments/release" --jq '[.protection_rules[] | select(.type == "required_reviewers") | .reviewers[]] | length'
check "release-process: needs an approval" 1 "$api/environments/release-process" --jq '[.protection_rules[] | select(.type == "required_reviewers") | .reviewers[]] | length'
check "published releases cannot be changed" true "$api/immutable-releases" --jq .enabled
check "token of workflows: read" read "$api/actions/permissions/workflow" --jq .default_workflow_permissions
check "workflows from outside: need approval" all_external_contributors "$api/actions/permissions/fork-pr-contributor-approval" --jq .approval_policy
check "private vulnerability reports" true "$api/private-vulnerability-reporting" --jq .enabled
check "secret scanning, push protection" enabled,enabled "$api" --jq '.security_and_analysis | .secret_scanning.status, .secret_scanning_push_protection.status'
check "rules: main, release tags" 'active main,active release tags' "$api/rulesets" --jq '.[] | "\(.enforcement) \(.name)"'
check "main: required checks" 'Format · Analyze · Test,Release process' "$api/rules/branches/main" --jq '.[] | select(.type == "required_status_checks") | .parameters.required_status_checks[].context'
tags=$(ruleset_id "release tags")
check "tags v*: cannot be moved or deleted, by nobody" 'bypass 0,deletion,update' "$api/rulesets/${tags:-0}" --jq '"bypass \(.bypass_actors | length)", .rules[].type'
[ "$bad" = 0 ] || { echo "Something is missing. Run this again, or set it by hand (docs/release.md)." >&2; exit 1; }
echo "All protections are in place."
