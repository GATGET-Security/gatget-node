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

- Without signing secrets, the APK is signed with a **debug key** that CI caches (`android-debug-keystore-v1`), so test builds install over each other.
- GitHub evicts caches that are unused for 7 days. A new debug key then means the next test build has to be installed after uninstalling the old one.
- The job summary shows the signing certificate's SHA-256. Builds install over each other only when it stays the same.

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
   - `apksigner` verifies the APK, the APK is not debug-signed, and its certificate matches `android/release-cert.sha256`.
4. The release contains `gatget-node-<version>.apk` and `gatget-node-<version>.apk.sha256`. The release notes list the APK checksum, the certificate fingerprint and the versionCode. Tags containing `-` (e.g. `v0.2.0-beta.1`) become pre-releases.

Users can verify a download with `sha256sum -c gatget-node-<version>.apk.sha256`.

## Moving from test builds to release builds

Test builds are signed with the CI debug key, releases with the release key.
Android does not allow changing the signer of an installed app. Switching
from a test build to the first release therefore requires **uninstalling
once**. Server profiles and secrets have to be entered again. From then on,
every release installs over the previous one.

## Store readiness checklist (future)

- [ ] Release keystore created and secrets configured (above)
- [ ] F-Droid metadata (`fastlane/metadata/android/{de,en-US}`)
- [ ] Play Store listing, privacy policy URL (the in-app statement exists)
- [ ] iOS: signing, App Store Connect, Face ID string (already in Info.plist)
