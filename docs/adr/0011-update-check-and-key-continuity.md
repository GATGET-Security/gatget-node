# 0011 – Optional update check and test-key continuity

**Status:** Accepted; test-key and signer-change parts superseded by [0012](0012-permanent-release-key.md) · **Date:** 2026-12 · Partly supersedes [0010](0010-release-signing.md) (test builds and the move to release builds)

## Context

0.2.0 was tested on real phones. Testers install CI builds, which are signed
with a debug-format key that lives only in this branch's Actions cache. Two
risks came up:

- GitHub evicts a cache after 7 days without use. CI then generated a **new** key without notice, and the next build could no longer be installed over the old one.
- `ci.yml` switched test builds to the release key as soon as release secrets existed. That would also have been a silent signer change.

At the same time an in-app update check was wanted, without an account,
without GitHub credentials in the app, and while the repository is private.

## Decision

**Test key continuity**

- The test key's certificate SHA-256 is pinned in `android/test-cert.sha256` (public data).
- `ci.yml` takes the key from the optional secret `ANDROID_TEST_KEYSTORE_BASE64`, otherwise it restores it from the cache. The cache is restore-only.
- A missing key fails the build instead of generating one.
- An APK whose certificate differs from the pin fails the build, and no artifact is uploaded.
- `ci.yml` never uses release keys.
- A manual `workflow_dispatch` run of `ci.yml` with `export_test_key=EXPORT` attaches the verified key as a one-day artifact, so the owner can store it as the secret. It only runs when started by hand.

**Signer changes need an explicit decision**

- `release.yml` still requires the release key pinned in `android/release-cert.sha256`.
- `release.yml` also refuses a key other than the test key unless the repository variable `SIGNING_CHANGE_APPROVED` is `true`.
- The options are documented in `docs/release.md`:
  - **Key rotation** (APK Signature Scheme v3 lineage from the test key to the release key). Test installs keep updating. It needs both keys and changes to `release.yml`.
  - **Uninstalling once.**

**Update check**

- The check is optional and off by default. It runs only when the user taps it, or at app start at most once a day after the user turned it on.
- It sends one anonymous `GET /repos/GATGET-Security/gatget-node/releases/latest`, with no token or cookie.
- Requests and redirects are limited to HTTPS on `api.github.com`, `github.com`, `objects.githubusercontent.com` and `release-assets.githubusercontent.com`. Redirects are followed by hand so that every hop is checked.
- While the repository is private, GitHub answers anonymous requests with 404. The app says so and stays quiet.
- A download is limited to 200 MiB and must match the size GitHub announces. It is hashed while streaming into the app's private cache.
- It is offered for installation only if all of these hold, checked through a small Android method channel:
  - the SHA-256 matches the published `.apk.sha256`,
  - the app ID is the same,
  - the versionCode is higher,
  - the signing certificates are identical, or the v3 lineage contains the installed certificate.
- Installation always goes through Android's installer dialog (`REQUEST_INSTALL_PACKAGES`, `FileProvider` limited to the update directory). Nothing is installed silently.

**Diagnostics**

- A local, size-limited log (300 entries) records connection, network, terminal and update state changes plus uncaught errors.
- Every message is sanitized before it is stored: addresses, host, server and guest names, user IDs, tickets, tokens, UUIDs and long random strings are removed.
- It never receives terminal input or output.
- The user can share, copy or clear it. Nothing is sent automatically.

## Consequences

- If the cache expires before the secret is set, CI stops building APKs until the key is restored. Updates stay possible, because the key is never replaced.
- The owner should store the test key as a secret soon (docs/release.md).
- The first release needs a signing decision. Until then the update check finds no release, or offers none that fails verification.
- No new Dart dependency. `FileProvider` comes from androidx.core, which is already pulled in by appcompat.
