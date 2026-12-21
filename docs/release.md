# Release and signing

See [ADR 0010](adr/0010-release-signing.md) for the reasons behind this setup.

## Version codes

Both workflows compute `versionCode` = minutes since 2026-01-01 UTC at build
time. Every newer build has a higher code than every older one, whether it
came from CI or from a release, so it can be installed over it. The
application ID `dev.gatget.node` never changes.

## Test builds (every push)

`.github/workflows/ci.yml` builds `app-release.apk` (arm64-v8a and
armeabi-v7a) and uploads it as the artifact `gatget-node-<version>-<sha>`,
together with a `.sha256` file.

All test builds are signed with the same **test key**. Every new test build
therefore installs over the previous one. See
[ADR 0011](adr/0011-update-check-and-key-continuity.md).

- The certificate SHA-256 is pinned in `android/test-cert.sha256`.
- The key comes from the secret `ANDROID_TEST_KEYSTORE_BASE64`. Without the secret it comes from the Actions cache of this branch (`android-debug-keystore-v1`, restore only).
- CI never generates a key. If none is available, the build fails.
- If the APK certificate differs from the pin, the build fails and no artifact is uploaded.
- `ci.yml` never uses release keys.

### Making the test key permanent (recommended, once)

GitHub evicts caches after 7 days without a CI run, and caches of this
branch are not visible to other branches. Store the key as a secret:

1. Run CI by hand with the export flag. Optionally run `gh workflow run` with `--ref` set to the branch that holds the cached key, for example the current development branch:

   ```bash
   gh workflow run ci.yml --ref claude/beautiful-noether-ljaybm -f export_test_key=EXPORT
   ```

2. Download the artifact `test-signing-key-delete-after-use`. It contains the key as base64 text, after its certificate was checked against the pin.
3. Store its content as the repository secret `ANDROID_TEST_KEYSTORE_BASE64`, for example with `gh secret set ANDROID_TEST_KEYSTORE_BASE64 < test-signing-key.base64.txt`.
4. Delete the artifact and the local file. The artifact expires after one day anyway.

The test key is an Android debug-format key (store password `android`). Treat
the secret as private all the same: anyone who has it can sign APKs that
install over test builds.

## One-time setup of the release key

1. On a trusted machine with a JDK, run:

   ```bash
   tool/release/create_keystore.sh            # default: ~/gatget-release/
   ```

   The script:
   - refuses to write the keystore into the repository,
   - creates a 4096-bit RSA key valid for about 27 years,
   - writes only the **public** certificate fingerprint to `android/release-cert.sha256`,
   - prints the commands to set the secrets.

2. **Back up the keystore and its password offline.** If they are lost, existing installations can never be updated again.

3. Commit `android/release-cert.sha256`.

4. Set the repository secrets (Settings → Secrets and variables → Actions, or with `gh secret set` as printed by the script):

   | Secret | Value |
   |---|---|
   | `ANDROID_KEYSTORE_BASE64` | `base64 -w0 gatget-release.jks` |
   | `ANDROID_KEYSTORE_PASSWORD` | keystore password |
   | `ANDROID_KEY_ALIAS` | `gatget` |
   | `ANDROID_KEY_PASSWORD` | the same password (PKCS12) |

CI writes `android/key.properties` and `android/release.jks` only at build
time and deletes them afterwards. Both are git-ignored. Never commit a
keystore, a password or `key.properties`.

## Publishing a release

1. Set `version:` in `pubspec.yaml` (e.g. `0.2.0+1`) and update `CHANGELOG.md`.
2. Tag the commit and push the tag: `git tag v0.2.0 && git push origin v0.2.0`.
3. `.github/workflows/release.yml` publishes the release **only if** all of these hold:
   - the tag matches the `pubspec.yaml` version,
   - format, analysis and tests pass,
   - all four signing secrets are set,
   - `apksigner` verifies the APK, the APK is not debug-signed, and its certificate matches `android/release-cert.sha256`,
   - a key other than the test key is approved with the repository variable `SIGNING_CHANGE_APPROVED` (see below).
4. The release contains `gatget-node-<version>.apk` and `gatget-node-<version>.apk.sha256`. The release notes list the APK checksum, the certificate fingerprint and the versionCode. Tags containing `-` (e.g. `v0.2.0-beta.1`) become pre-releases.

## In-app update check

Settings → Updates. Off by default.

- It sends one anonymous request to `api.github.com/repos/GATGET-Security/gatget-node/releases/latest`. Pre-releases and drafts are not considered.
- While the repository is private, GitHub answers with 404 and the app says that no public release is visible. No credentials are ever stored in the app.
- Before offering an installation, the app checks:
  - the SHA-256 against `<apk>.sha256`,
  - the app ID,
  - the higher versionCode,
  - the signing certificate.
- Android's installer then asks for confirmation.

Users can verify a download with `sha256sum -c gatget-node-<version>.apk.sha256`.

## Moving from test builds to release builds

Android does not allow changing the signer of an installed app in place.
Test builds are signed with the test key, so a release signed with another
key cannot update them.

- `release.yml` refuses such a release until the repository variable `SIGNING_CHANGE_APPROVED` is `true`.
- The in-app update check refuses such an APK (signature mismatch) and never offers it.

Decide first, then set the variable. **Nothing changes until then.**

### Option A, key rotation (recommended)

Test installs keep updating. Sign releases with an APK Signature Scheme v3
lineage from the test key to the release key:

```bash
apksigner rotate --out lineage.bin \
  --old-signer --ks test.keystore --ks-key-alias androiddebugkey \
  --new-signer --ks gatget-release.jks --ks-key-alias gatget
apksigner sign --ks test.keystore --ks-key-alias androiddebugkey \
  --next-signer --ks gatget-release.jks --ks-key-alias gatget \
  --lineage lineage.bin --rotation-min-sdk-version 28 app-release.apk
```

- Android 9 and newer accept the new key through the lineage. Android 7 and 8 keep verifying the old key.
- The in-app check accepts a lineage that contains the installed certificate.
- This needs both keys in `release.yml` and changes to its certificate checks. Only implement it after an explicit decision.

### Option B, uninstall once

Switch to the release key and uninstall test builds once before installing
the first release. Server profiles and secrets have to be entered again.

## Store readiness checklist (future)

- [ ] Release keystore created and secrets configured (above)
- [ ] F-Droid metadata (`fastlane/metadata/android/{de,en-US}`)
- [ ] Play Store listing, privacy policy URL (the in-app statement exists)
- [ ] iOS: signing, App Store Connect, Face ID string (already in Info.plist)
