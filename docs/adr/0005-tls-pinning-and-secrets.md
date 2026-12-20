# 0005 – TLS trust-on-first-use pinning and secret storage

**Status:** Accepted · **Date:** 2026-12

## Context

Proxmox installs a self-signed certificate by default, and most homelabs keep
it. Many clients offer "ignore certificate errors", which silently enables
man-in-the-middle attacks. Credentials such as API tokens can grant
root-equivalent access.

## Decision

**TLS**

- HTTPS only. `http://` input is rejected with an explanation.
- System-trusted certificates (Let's Encrypt, internal CA installed on the device) are accepted through normal validation.
- **Self-signed and untrusted certificates:**
  1. Before the first login, `SocketCertificateProbe` fetches the certificate (handshake only, no data sent).
  2. The app shows the subject, issuer, validity and **SHA-256 fingerprint**, with instructions to compare it in the web UI.
  3. On approval the fingerprint is pinned to the profile.
  4. `PinnedHttpClientFactory.badCertificateCallback` accepts a certificate only when its fingerprint equals the pin **and** the request host equals the profile host.
  5. The pin is also used for termproxy WebSockets.
- **Changed certificate:** the connection fails with `ProxmoxCertificateException(isMismatch)`. The UI shows a prominent warning and the new fingerprint. The user must explicitly trust it again.
- There is no "accept all" code path anywhere.

**Secrets**

- Token secrets and, if the user opts in, passwords are stored in `flutter_secure_storage`:
  - Android Keystore-backed encryption
  - iOS Keychain with `unlocked_this_device` accessibility
- Profiles in shared preferences contain no secrets.
- Android `allowBackup=false` and data-extraction rules exclude all app data from cloud backup and device transfer.
- Passwords are not saved by default. API tokens are recommended in the UI, because they can be scoped and revoked.
- Password sessions use the 2-hour Proxmox ticket, renewed after 60 minutes. The CSRF token is sent on writes only.

**App lock**

- Optional biometric or device-credential lock with a grace period of immediately, 1 minute or 5 minutes.
- Turning it on or off requires authentication.

## Known limitations / follow-ups

- The pin is on the leaf certificate. Certificate rotation requires re-approval, which is intended.
- No WebAuthn/passkey TFA. Users get a clear message and can use TOTP or a token instead.
- Android recents-screen snapshots are not blurred yet. `FLAG_SECURE` is under consideration together with an option, because it also blocks screenshots.
- Validation on real devices is pending (see STATUS.md).
