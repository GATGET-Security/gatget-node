#!/usr/bin/env bash
# Step 1 of going public (docs/release.md): creates the permanent
# release key of GATGET Node. Run it once, on your own trusted computer
# (macOS, Linux, or Windows with Git Bash / WSL). Requires a JDK (keytool).
#
#   tool/release/create_keystore.sh [output-dir]     # default: ~/gatget-release
#
# - The keystore is never written into a git repository.
# - The password is entered hidden and reaches keytool through the
#   environment: never on a command line, in shell history or in a file.
# - Only public data is printed: the certificate fingerprint.
set -euo pipefail

alias=gatget
case "${1:-}" in -h|--help) sed -n '2,12p' "$0"; exit 0 ;; esac
out_dir=${1:-"$HOME/gatget-release"}
keystore="$out_dir/gatget-release.jks"

command -v keytool >/dev/null || { echo "keytool not found. Install a JDK (17 or newer)." >&2; exit 1; }
mkdir -p "$out_dir"
chmod 700 "$out_dir" 2>/dev/null || true
if git -C "$out_dir" rev-parse --is-inside-work-tree >/dev/null 2>&1; then
  echo "Refusing: $out_dir is inside a git repository. Choose a directory outside of any repository." >&2
  exit 1
fi
if [ -e "$keystore" ]; then
  echo "$keystore already exists. Keep using it: a second key would break updates." >&2
  exit 1
fi

echo "Choose a strong password (at least 16 characters), ideally generated and"
echo "saved by your password manager. Input is hidden."
read -r -s -p "Keystore password: " pass; echo
read -r -s -p "Repeat password:   " pass2; echo
[ "$pass" = "$pass2" ] || { echo "The passwords differ. Nothing was created." >&2; exit 1; }
unset pass2
[ ${#pass} -ge 16 ] || { echo "The password is shorter than 16 characters. Nothing was created." >&2; exit 1; }

# PKCS12 protects key and store with the same password.
export GATGET_KS_PASS="$pass"
unset pass
umask 077
keytool -genkeypair -keystore "$keystore" -storetype PKCS12 -alias "$alias" \
  -keyalg RSA -keysize 4096 -sigalg SHA256withRSA -validity 10000 \
  -dname "CN=GATGET Node Release" \
  -storepass:env GATGET_KS_PASS -keypass:env GATGET_KS_PASS >/dev/null 2>&1
chmod 600 "$keystore" 2>/dev/null || true

# Reading the certificate back proves that keystore, alias and password fit.
fingerprint=$(keytool -list -v -keystore "$keystore" -alias "$alias" -storepass:env GATGET_KS_PASS 2>/dev/null \
  | sed -n 's/^[[:space:]]*SHA256: *//p' | head -1)
unset GATGET_KS_PASS
[ -n "$fingerprint" ] || { echo "Could not read the new certificate back." >&2; exit 1; }
hex=$(printf '%s' "$fingerprint" | tr -d ':' | tr 'A-F' 'a-f')
printf '%s\n' "$hex" > "$out_dir/release-cert.sha256"

cat <<INFO

Keystore created: $keystore

Certificate SHA-256 (public, also saved in $out_dir/release-cert.sha256):

  $hex

Next:
  1. Back up the keystore now (encrypted medium) and keep the password in your
     password manager. If either is lost, installed apps can never be updated.
  2. Send the 64 characters above to the maintainer. They are public.
  3. Go on with docs/release.md, step 3.
INFO
