#!/usr/bin/env bash
# Step 7 of going public (docs/release.md): stores the release
# key as secrets of the protected GitHub environment "release", which only
# the job of release.yml that signs uses (ADR 0033). CI and other branches
# never see them. Requires a JDK (keytool) and the GitHub CLI (gh), logged in with
# admin rights on the repo; the environment must exist and be protected.
#
#   tool/release/set_github_secrets.sh [keystore]   # default: ~/gatget-release/gatget-release.jks
#
# - The password is entered once, hidden, and checked against the keystore
#   before anything is uploaded.
# - Keystore and password reach gh through pipes: no base64 copy on disk,
#   nothing on a command line, in shell history or on screen.
# - GitHub encrypts secrets on upload; afterwards only their names are visible.
set -euo pipefail

repo=GATGET-Security/gatget-node
env_name=release
alias=gatget
case "${1:-}" in -h|--help) sed -n '2,15p' "$0"; exit 0 ;; esac
keystore=${1:-"$HOME/gatget-release/gatget-release.jks"}

command -v keytool >/dev/null || { echo "keytool not found. Install a JDK (17 or newer)." >&2; exit 1; }
command -v gh >/dev/null || { echo "gh (GitHub CLI) not found: https://cli.github.com" >&2; exit 1; }
[ -f "$keystore" ] || { echo "Keystore not found: $keystore" >&2; exit 1; }
gh auth status >/dev/null 2>&1 || { echo "gh is not logged in. Run: gh auth login" >&2; exit 1; }
gh api "repos/$repo/environments/$env_name" >/dev/null 2>&1 || { echo "Environment '$env_name' not found in $repo. Run tool/release/protect_repository.sh first." >&2; exit 1; }
# Without this rule any branch could use the key.
refs=$(gh api "repos/$repo/environments/$env_name/deployment-branch-policies" --jq '[.branch_policies[] | "\(.type) \(.name)"] | join(",")')
if [ "$refs" != "branch main" ]; then
  echo "Environment '$env_name' must allow the branch main only (found: ${refs:-every branch}). Run tool/release/protect_repository.sh first." >&2
  exit 1
fi
gh secret list --repo "$repo" --env "$env_name" >/dev/null 2>&1 || { echo "gh cannot manage the secrets of $repo (admin rights needed)." >&2; exit 1; }

read -r -s -p "Keystore password: " pass; echo
export GATGET_KS_PASS="$pass"
fingerprint=$(keytool -list -v -keystore "$keystore" -alias "$alias" -storepass:env GATGET_KS_PASS 2>/dev/null \
  | sed -n 's/^[[:space:]]*SHA256: *//p' | head -1) || true
unset GATGET_KS_PASS
if [ -z "$fingerprint" ]; then
  unset pass
  echo "Wrong password, or the keystore has no key '$alias'. Nothing was uploaded." >&2
  exit 1
fi
hex=$(printf '%s' "$fingerprint" | tr -d ':' | tr 'A-F' 'a-f')
echo "Key found. Certificate SHA-256: $hex"
read -r -p "Upload this key to the secrets of $repo? [y/N] " answer
case "$answer" in y|Y|yes|j|J|ja) ;; *) unset pass; echo "Cancelled. Nothing was uploaded."; exit 1 ;; esac

base64 < "$keystore" | tr -d '\r\n' | gh secret set ANDROID_KEYSTORE_BASE64 --repo "$repo" --env "$env_name"
printf '%s' "$pass" | gh secret set ANDROID_KEYSTORE_PASSWORD --repo "$repo" --env "$env_name"
printf '%s' "$pass" | gh secret set ANDROID_KEY_PASSWORD --repo "$repo" --env "$env_name"
printf '%s' "$alias" | gh secret set ANDROID_KEY_ALIAS --repo "$repo" --env "$env_name"
unset pass

echo
echo "Secrets stored in the '$env_name' environment (GitHub shows names and dates only):"
gh secret list --repo "$repo" --env "$env_name" | grep -E '^ANDROID_(KEYSTORE_BASE64|KEYSTORE_PASSWORD|KEY_ALIAS|KEY_PASSWORD)[[:space:]]' | sed 's/^/  /'
echo
echo "Next: send the fingerprint above to the maintainer, or commit it as android/release-cert.sha256."
