# Release and signing

## Test builds (every push)

`.github/workflows/ci.yml` builds `app-release.apk` and uploads it as the
artifact `gatget-node-<version>-<sha>` (plus a `.sha256` file).

Without signing secrets, the APK is signed with a **debug key**. CI caches
that key so consecutive test builds can be installed over each other. GitHub
evicts caches that are unused for 7 days, though, and a new key then requires
uninstalling the old build. Configure a release key (below) for reliable
updates.

## Release signing

1. Create a keystore once and keep it offline, with a backup:

   ```bash
   keytool -genkeypair -v -keystore gatget-release.jks -alias gatget \
     -keyalg RSA -keysize 4096 -validity 10000
   ```

2. Add these repository secrets (Settings → Secrets and variables → Actions):

   | Secret | Value |
   |---|---|
   | `ANDROID_KEYSTORE_BASE64` | `base64 -w0 gatget-release.jks` |
   | `ANDROID_KEYSTORE_PASSWORD` | keystore password |
   | `ANDROID_KEY_ALIAS` | `gatget` |
   | `ANDROID_KEY_PASSWORD` | key password |

3. CI writes `android/key.properties` and `android/release.jks` at build time. Both are git-ignored and never committed.

## Publishing a release

1. Update `version:` in `pubspec.yaml` and `CHANGELOG.md`.
2. Tag and push, e.g. `git tag v0.1.0 && git push origin v0.1.0`.
3. `.github/workflows/release.yml` runs the tests, builds a signed APK and creates a GitHub release with the APK and its SHA-256 checksum. Tags containing `-` (e.g. `v0.2.0-beta.1`) become pre-releases.

## Store readiness checklist (future)

- [ ] Release keystore configured (above)
- [ ] F-Droid metadata (`fastlane/metadata/android/{de,en-US}`)
- [ ] Play Store listing, privacy policy URL (the in-app statement exists)
- [ ] iOS: signing, App Store Connect, Face ID string (already in Info.plist)
