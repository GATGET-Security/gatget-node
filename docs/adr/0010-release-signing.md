# 0010 – Release signing, version codes and the release workflow

**Status:** Accepted, partly superseded by [0011](0011-update-check-and-key-continuity.md) (test key, move to release builds) · **Date:** 2026-12

## Context

The 0.1 test APK was signed with a debug key cached in CI and had
`versionCode = github.run_number` of the CI workflow. The release workflow
has its own run counter, starting at 1. A release would therefore have had a
*lower* version code than the installed test build and could not be
installed over it. A release signed with a different key cannot be installed
over an existing app either.

## Decision

- **versionCode** = minutes since 2026-01-01 UTC, computed at build time in both `ci.yml` and `release.yml`. It increases with every build, whatever the workflow, and stays far below Android's limit for decades.
- **Application ID** stays `dev.gatget.node`.
- **One permanent release key**, created once with `tool/release/create_keystore.sh` outside the repository and backed up offline. CI receives it only through repository secrets.
- Its public certificate fingerprint is committed in `android/release-cert.sha256`.
- **`release.yml` refuses to publish** unless:
  - the tag matches the `pubspec.yaml` version,
  - format, analysis and tests pass,
  - all signing secrets are present,
  - the APK verifies with `apksigner`, is not debug-signed, and its certificate matches the committed fingerprint.
- Each release contains the APK, a `.sha256` file and, in the notes, the APK checksum and the certificate fingerprint.
- **CI test builds** keep the cached debug key (cache key `android-debug-keystore-v1`), so they still install over earlier test builds. The job summary prints the signing certificate.
- Release APKs contain arm64-v8a and armeabi-v7a only. x86_64 is used by emulators and a few Chromebooks, and dropping it saves about a third of the size.

## Consequences

- Moving from a debug-signed test build to the first release-signed build requires **uninstalling once**. Android does not allow a signer change in place. Server profiles and secrets have to be entered again.
- If the release key is lost, existing installations can never be updated. The backup is the owner's responsibility.
