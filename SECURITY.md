# Security policy

GATGET Node holds credentials that can control entire servers, so we treat
security reports with priority.

## Reporting a vulnerability

Please **do not open a public issue**. Use GitHub's private vulnerability
reporting instead:
[Security → Report a vulnerability](https://github.com/GATGET-Security/gatget-node/security/advisories/new).

Include the affected version, the steps to reproduce and the impact. We aim
to acknowledge reports within 7 days.

## Supported versions

Only the latest release receives security fixes during the 0.x phase.

## Security model (summary)

- **Transport:**
  - HTTPS only; cleartext HTTP is rejected.
  - Certificates trusted by the system are accepted normally.
  - Self-signed certificates are accepted only after the user reviewed and approved their SHA-256 fingerprint (trust on first use).
  - The approved certificate is then pinned per host. A changed certificate blocks the connection and is shown as a warning.
- **Credentials:**
  - API token secrets and (optionally) passwords are stored in Android Keystore / iOS Keychain via `flutter_secure_storage`.
  - Never in plain preferences, logs or backups.
  - Android app-data backup and device transfer are disabled.
- **Sessions:** password logins use a Proxmox ticket with CSRF token, renewed before expiry. TOTP and recovery-key 2FA are supported.
- **Remote access:** the optional WireGuard tunnel carries only this app's traffic, to the server of the user's own profile. Certificates and SSH host keys are checked inside it as well. Keys are stored like credentials.
- **App lock:** optional biometric or device-credential lock with a configurable grace period.
- **Actions:** every change belongs to the server and guest named in its confirmation. If another server becomes active meanwhile, it is refused. A lost answer is shown as unknown and never repeated.
- **No third-party network traffic:** no analytics, crash reporting, ads or remote config. The app only connects to servers and VPN endpoints the user adds, and to GitHub if the user switches the update check on.
- **Tests and CI** never use real credentials. They run against the built-in demo, simulated servers and a Proxmox VE that is installed for one run and thrown away.

See [docs/adr/0005-tls-pinning-and-secrets.md](docs/adr/0005-tls-pinning-and-secrets.md)
for details and known limitations.
