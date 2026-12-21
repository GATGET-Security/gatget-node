#!/usr/bin/env bash
# Creates the permanent release signing key for GATGET Node, outside the
# repository, and prints what to configure. Run it once, on a trusted
# machine. Nothing secret is written into the repository: only the public
# certificate fingerprint goes to android/release-cert.sha256.
#
#   tool/release/create_keystore.sh [output-dir]
#
# Requires: keytool (JDK 17+). Optional: gh (GitHub CLI) to set the secrets.
set -euo pipefail

repo_root=$(cd "$(dirname "$0")/../.." && pwd)
out_dir=${1:-"$HOME/gatget-release"}
keystore="$out_dir/gatget-release.jks"
alias=gatget

case "$(cd "$(dirname "$out_dir")" 2>/dev/null && pwd)/$(basename "$out_dir")" in
  "$repo_root"*) echo "Refusing to create the keystore inside the repository." >&2; exit 1 ;;
esac
if [ -e "$keystore" ]; then
  echo "$keystore already exists. A second key would break updates; keep using the existing one." >&2
  exit 1
fi
command -v keytool >/dev/null || { echo "keytool not found (install a JDK)." >&2; exit 1; }

mkdir -p "$out_dir"
chmod 700 "$out_dir"
read -r -s -p "Keystore password (min. 12 characters): " pass; echo
read -r -s -p "Repeat password: " pass2; echo
[ "$pass" = "$pass2" ] || { echo "Passwords differ." >&2; exit 1; }
[ ${#pass} -ge 12 ] || { echo "Password too short." >&2; exit 1; }

# PKCS12 uses the store password for the key as well. Passed via the
# environment so it does not show up in the process list.
export GATGET_KS_PASS="$pass"
keytool -genkeypair -keystore "$keystore" -storetype PKCS12 -alias "$alias" \
  -keyalg RSA -keysize 4096 -validity 10000 \
  -dname "CN=GATGET Node Release" -storepass:env GATGET_KS_PASS -keypass:env GATGET_KS_PASS >/dev/null
chmod 600 "$keystore"

fingerprint=$(keytool -list -v -keystore "$keystore" -alias "$alias" -storepass:env GATGET_KS_PASS \
  | sed -n 's/^.*SHA256: *//p' | head -1)
unset GATGET_KS_PASS
echo "$fingerprint" > "$repo_root/android/release-cert.sha256"

cat <<INFO

Keystore created: $keystore
Back it up now (offline, e.g. an encrypted USB stick and a password manager).
If it is lost, existing installations can never be updated again.

Certificate SHA-256 (public, written to android/release-cert.sha256):
  $fingerprint

Next steps:
  1. Commit android/release-cert.sha256.
  2. Set the repository secrets (values are read from your shell, not echoed):

     base64 -w0 "$keystore" | gh secret set ANDROID_KEYSTORE_BASE64
     gh secret set ANDROID_KEY_ALIAS --body "$alias"
     gh secret set ANDROID_KEYSTORE_PASSWORD   # paste the password when asked
     gh secret set ANDROID_KEY_PASSWORD        # same password (PKCS12)

  3. Tag a release: git tag v0.2.0 && git push origin v0.2.0
INFO
