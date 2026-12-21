# 0012 – One permanent release key for every APK

**Status:** Accepted, partly superseded by [0013](0013-protected-release-path.md) (CI builds keep the test key; release signing only on a protected path) · **Date:** 2026-12 · Supersedes the test-key and rotation parts of [0011](0011-update-check-and-key-continuity.md)

## Context

Test builds were signed with an Android debug-format key that lived only in
the Actions cache of one branch. GitHub evicts such a cache after 7 days
without use, and other branches cannot see it at all. ADR 0011 protected
that key and offered two ways to reach release signing: key rotation, or
uninstalling once.

The owner decided on 2026-12-21:
- create a new, permanent release key,
- accept a one-time reinstall on the test phone,
- do not export the old test key.

## Decision

- **One release key signs every APK.** This covers CI builds on every push and releases on tags.
- **The key:** RSA 4096, PKCS12, alias `gatget`, valid for 10,000 days, DN `CN=GATGET Node Release` (no personal data).
  - It is created with `tool/release/create_keystore.sh` on the owner's computer, never in CI.
  - The owner backs it up offline.
- **Secrets:** the key reaches GitHub only as the repository secrets `ANDROID_KEYSTORE_BASE64`, `ANDROID_KEYSTORE_PASSWORD`, `ANDROID_KEY_PASSWORD` and `ANDROID_KEY_ALIAS`.
  - `tool/release/set_github_secrets.sh` checks the password against the keystore before uploading.
  - It uploads through pipes only.
- **Pin:** the public certificate fingerprint is pinned in `android/release-cert.sha256`. Committing it is the switch.
  - With the pin present, CI signs only with the release key.
  - Without it, CI uses the test key during the transition.
  - There is no fallback between the two.
- **Build script:** `tool/release/build_signed_apk.sh`, used by both workflows:
  - decodes the keystore into a private temporary directory inside the build step and deletes it afterwards,
  - passes passwords to Gradle only through that step's environment,
  - checks the key against the pin before building and the APK's certificate after building.
- **Gradle** reads the key from environment variables, or from `key.properties` for local builds. `GATGET_REQUIRE_RELEASE_KEY=true` forbids the debug fallback.
- **Removed:** the test-key export, the `SIGNING_CHANGE_APPROVED` gate and the rotation option. The owner's decision replaces them.
- **Unchanged:** the in-app update check still accepts only the same signer, or a v3 lineage that contains it, as Android does.

## Consequences

- Test installs signed with the old key must be uninstalled once. Afterwards every CI build and every release installs as an update, on every branch.
- Losing the key or its password ends updates for all installations. The offline backup is essential.
- Anyone with write access to the repository can use the secrets in a workflow, so write access stays limited to trusted people.
- Once the first release-signed APK is installed, the test-key mode, `android/test-cert.sha256` and the old cache are removed.
